import { BedrockRuntimeClient, InvokeModelCommand } from '@aws-sdk/client-bedrock-runtime';
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, DeleteCommand, GetCommand, PutCommand, QueryCommand, ScanCommand, UpdateCommand } from '@aws-sdk/lib-dynamodb';
import { S3Client, PutObjectCommand } from '@aws-sdk/client-s3';
import { SNSClient, PublishCommand } from '@aws-sdk/client-sns';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { randomUUID } from 'node:crypto';

const ddb = DynamoDBDocumentClient.from(new DynamoDBClient({}));
const bedrock = new BedrockRuntimeClient({});
const s3 = new S3Client({});
const sns = new SNSClient({});

const {
  USERS_TABLE,
  TASKS_TABLE,
  COMMENTS_TABLE,
  ATTACHMENTS_TABLE,
  NOTIFICATIONS_TABLE,
  ATTACHMENTS_BUCKET,
  SNS_TOPIC_ARN,
  BEDROCK_MODEL_ID = 'anthropic.claude-3-haiku-20240307-v1:0',
} = process.env;

export const handler = async (event) => {
  try {
    const user = claimsToUser(event.requestContext?.authorizer?.claims ?? {});
    const method = event.httpMethod;
    const path = event.resource ?? event.path;
    const body = event.body ? JSON.parse(event.body) : {};

    if (method === 'POST' && path === '/auth/profile') return ok(await upsertProfile(user, body));
    if (method === 'GET' && path === '/users/me') return ok(await getProfile(user));
    if (method === 'GET' && path === '/users/interns') return ok(await listInterns(user));
    if (method === 'POST' && path === '/ai/generate-tasks') return ok(await generateTasks(user, body));
    if (method === 'POST' && path === '/tasks') return ok(await createTask(user, body), 201);
    if (method === 'GET' && path === '/tasks') return ok(await listTasks(user));
    if (method === 'GET' && path === '/tasks/{taskId}') return ok(await getTaskForUser(user, event.pathParameters.taskId));
    if (method === 'PUT' && path === '/tasks/{taskId}') return ok(await updateTask(user, event.pathParameters.taskId, body));
    if (method === 'PUT' && path === '/tasks/{taskId}/status') return ok(await updateTaskStatus(user, event.pathParameters.taskId, body.status));
    if (method === 'DELETE' && path === '/tasks/{taskId}') return ok(await deleteTask(user, event.pathParameters.taskId));
    if (method === 'POST' && path === '/tasks/{taskId}/comments') return ok(await addComment(user, event.pathParameters.taskId, body), 201);
    if (method === 'GET' && path === '/tasks/{taskId}/comments') return ok(await listComments(user, event.pathParameters.taskId));
    if (method === 'POST' && path === '/tasks/{taskId}/attachments') return ok(await createAttachmentUpload(user, event.pathParameters.taskId, body), 201);
    if (method === 'GET' && path === '/tasks/{taskId}/attachments') return ok(await listAttachments(user, event.pathParameters.taskId));
    if (method === 'POST' && path === '/notifications/send') return ok(await sendNotification(user, body), 201);
    if (method === 'GET' && path === '/notifications') return ok(await listNotifications(user));
    if (method === 'PUT' && path === '/notifications/{notificationId}/read') return ok(await markNotificationRead(user, event.pathParameters.notificationId));

    return json({ message: 'Route not found' }, 404);
  } catch (error) {
    console.error(error);
    return json({ message: error.message ?? 'Internal error' }, error.statusCode ?? 500);
  }
};

function claimsToUser(claims) {
  const groups = (claims['cognito:groups'] ?? '').split(',').filter(Boolean);
  return {
    userId: claims.sub,
    email: claims.email,
    fullName: claims.name ?? claims.email,
    groups,
    role: groups.includes('admin') ? 'admin' : groups.includes('instructor') ? 'instructor' : 'intern',
  };
}

async function upsertProfile(user, body) {
  const now = new Date().toISOString();
  const item = {
    userId: user.userId,
    email: user.email,
    fullName: body.fullName ?? user.fullName,
    role: user.role,
    cognitoSub: user.userId,
    department: body.department ?? 'general',
    instructorId: body.instructorId,
    updatedAt: now,
    createdAt: body.createdAt ?? now,
  };
  await ddb.send(new PutCommand({ TableName: USERS_TABLE, Item: item }));
  return item;
}

async function getProfile(user) {
  const result = await ddb.send(new GetCommand({ TableName: USERS_TABLE, Key: { userId: user.userId } }));
  return result.Item ?? upsertProfile(user, {});
}

async function listInterns(user) {
  requireRole(user, ['admin', 'instructor']);
  const result = await ddb.send(new ScanCommand({
    TableName: USERS_TABLE,
    FilterExpression: user.role === 'admin' ? '#role = :role' : '#role = :role AND instructorId = :instructorId',
    ExpressionAttributeNames: { '#role': 'role' },
    ExpressionAttributeValues: user.role === 'admin'
      ? { ':role': 'intern' }
      : { ':role': 'intern', ':instructorId': user.userId },
  }));
  return result.Items ?? [];
}

async function createTask(user, body) {
  requireRole(user, ['admin', 'instructor']);

  // Support both multi-assignees array and legacy single assignedTo
  let assignees = body.assignees ?? [];
  if (assignees.length === 0 && body.assignedTo) {
    assignees = [{ userId: body.assignedTo, name: '', taskRole: 'Assigné' }];
  }
  if (assignees.length === 0) throw httpError(400, 'Au moins un assigné requis');

  // Validate all assignees
  for (const assignee of assignees) {
    const intern = await ddb.send(new GetCommand({ TableName: USERS_TABLE, Key: { userId: assignee.userId } }));
    if (!intern.Item || intern.Item.role !== 'intern') {
      throw httpError(400, `L'utilisateur ${assignee.userId} n'est pas un stagiaire`);
    }
    if (user.role === 'instructor' && intern.Item.instructorId !== user.userId) {
      throw httpError(403, 'L\'instructeur ne peut assigner qu\'à ses propres stagiaires');
    }
  }

  const assigneeIds = assignees.map(a => a.userId);
  const primaryAssignee = assigneeIds[0];
  const projectType = assignees.length > 1 ? 'group' : 'solo';

  const now = new Date().toISOString();
  const task = {
    taskId: randomUUID(),
    title: body.title,
    description: body.description,
    assignedTo: primaryAssignee,
    assignees,
    assigneeIds,
    projectType,
    createdBy: user.userId,
    status: 'A faire',
    priority: body.priority ?? 'Moyenne',
    category: body.category ?? 'Stage',
    deadline: body.deadline,
    deliverable: body.deliverable,
    validationCriteria: body.validationCriteria ?? [],
    source: body.source ?? 'manual',
    createdAt: now,
    updatedAt: now,
  };
  await ddb.send(new PutCommand({ TableName: TASKS_TABLE, Item: task }));

  // Notify all assignees
  for (const assignee of assignees) {
    await notifyInternal(
      assignee.userId,
      task.taskId,
      'Nouvelle tâche assignée',
      `${projectType === 'group' ? '[Groupe] ' : ''}${task.title}`,
    );
  }
  return task;
}

async function listTasks(user) {
  if (user.role === 'admin') {
    const result = await ddb.send(new ScanCommand({ TableName: TASKS_TABLE }));
    return result.Items ?? [];
  }

  if (user.role === 'intern') {
    // Scan all tasks and filter by assignee membership in app code
    // Handles both legacy (assignedTo) and new (assignees array) formats
    const result = await ddb.send(new ScanCommand({ TableName: TASKS_TABLE }));
    const all = result.Items ?? [];
    return all.filter(t => {
      if (t.assignedTo === user.userId) return true;
      if (Array.isArray(t.assigneeIds) && t.assigneeIds.includes(user.userId)) return true;
      if (Array.isArray(t.assignees) && t.assignees.some(a => a.userId === user.userId)) return true;
      return false;
    });
  }

  // Instructor: query by createdBy-index
  const result = await ddb.send(new QueryCommand({
    TableName: TASKS_TABLE,
    IndexName: 'createdBy-index',
    KeyConditionExpression: 'createdBy = :userId',
    ExpressionAttributeValues: { ':userId': user.userId },
  }));
  return result.Items ?? [];
}

async function getTaskForUser(user, taskId) {
  const task = await getTask(taskId);
  authorizeTaskAccess(user, task);
  return task;
}

async function updateTask(user, taskId, body) {
  requireRole(user, ['admin', 'instructor']);
  const task = await getTask(taskId);
  authorizeTaskAccess(user, task);

  // Recalculate assignees if provided
  let updates = { ...body };
  if (body.assignees && Array.isArray(body.assignees)) {
    updates.assigneeIds = body.assignees.map(a => a.userId);
    updates.assignedTo = updates.assigneeIds[0];
    updates.projectType = body.assignees.length > 1 ? 'group' : 'solo';
  }

  const next = { ...task, ...updates, taskId, updatedAt: new Date().toISOString() };
  await ddb.send(new PutCommand({ TableName: TASKS_TABLE, Item: next }));
  return next;
}

async function updateTaskStatus(user, taskId, status) {
  const task = await getTask(taskId);
  authorizeTaskAccess(user, task);
  if (user.role === 'intern' && !['A faire', 'En cours', 'Bloque', 'Soumis'].includes(status)) {
    throw httpError(403, 'Intern cannot set validation status');
  }
  await ddb.send(new UpdateCommand({
    TableName: TASKS_TABLE,
    Key: { taskId },
    UpdateExpression: 'SET #status = :status, updatedAt = :updatedAt',
    ExpressionAttributeNames: { '#status': 'status' },
    ExpressionAttributeValues: { ':status': status, ':updatedAt': new Date().toISOString() },
  }));
  return { taskId, status };
}

async function deleteTask(user, taskId) {
  requireRole(user, ['admin']);
  await ddb.send(new DeleteCommand({ TableName: TASKS_TABLE, Key: { taskId } }));
  return { deleted: true };
}

async function addComment(user, taskId, body) {
  await getTaskForUser(user, taskId);
  const comment = {
    commentId: randomUUID(),
    taskId,
    authorId: user.userId,
    message: body.message,
    createdAt: new Date().toISOString(),
  };
  await ddb.send(new PutCommand({ TableName: COMMENTS_TABLE, Item: comment }));
  return comment;
}

async function listComments(user, taskId) {
  await getTaskForUser(user, taskId);
  const result = await ddb.send(new QueryCommand({
    TableName: COMMENTS_TABLE,
    IndexName: 'taskId-index',
    KeyConditionExpression: 'taskId = :taskId',
    ExpressionAttributeValues: { ':taskId': taskId },
  }));
  return result.Items ?? [];
}

async function createAttachmentUpload(user, taskId, body) {
  await getTaskForUser(user, taskId);
  const attachmentId = randomUUID();
  const s3Key = `${taskId}/${attachmentId}-${body.fileName}`;
  const command = new PutObjectCommand({
    Bucket: ATTACHMENTS_BUCKET,
    Key: s3Key,
    ContentType: body.contentType ?? 'application/octet-stream',
  });
  const uploadUrl = await getSignedUrl(s3, command, { expiresIn: 900 });
  const item = { attachmentId, taskId, fileName: body.fileName, s3Key, uploadedBy: user.userId, createdAt: new Date().toISOString() };
  await ddb.send(new PutCommand({ TableName: ATTACHMENTS_TABLE, Item: item }));
  return { ...item, uploadUrl };
}

async function listAttachments(user, taskId) {
  await getTaskForUser(user, taskId);
  const result = await ddb.send(new QueryCommand({
    TableName: ATTACHMENTS_TABLE,
    IndexName: 'taskId-index',
    KeyConditionExpression: 'taskId = :taskId',
    ExpressionAttributeValues: { ':taskId': taskId },
  }));
  return result.Items ?? [];
}

async function generateTasks(user, body) {
  requireRole(user, ['admin', 'instructor']);
  const prompt = `Genere uniquement du JSON valide pour des taches de stage. Contexte: ${JSON.stringify(body)}. Schema: {"tasks":[{"title":"","description":"","difficulty":"","estimatedDuration":"","deliverable":"","validationCriteria":[""]}]}`;
  const response = await bedrock.send(new InvokeModelCommand({
    modelId: BEDROCK_MODEL_ID,
    contentType: 'application/json',
    accept: 'application/json',
    body: JSON.stringify({
      anthropic_version: 'bedrock-2023-05-31',
      max_tokens: 1200,
      messages: [{ role: 'user', content: [{ type: 'text', text: prompt }] }],
    }),
  }));
  const raw = JSON.parse(Buffer.from(response.body).toString('utf8'));
  const text = raw.content?.[0]?.text ?? '{"tasks":[]}';
  return JSON.parse(text);
}

async function sendNotification(user, body) {
  requireRole(user, ['admin', 'instructor']);
  await notifyInternal(body.userId, body.taskId, body.title, body.message);
  return { sent: true };
}

async function notifyInternal(userId, taskId, title, message) {
  const item = { notificationId: randomUUID(), userId, taskId, title, message, status: 'unread', createdAt: new Date().toISOString() };
  await ddb.send(new PutCommand({ TableName: NOTIFICATIONS_TABLE, Item: item }));
  if (SNS_TOPIC_ARN) {
    await sns.send(new PublishCommand({ TopicArn: SNS_TOPIC_ARN, Subject: title, Message: message }));
  }
  return item;
}

async function listNotifications(user) {
  const result = await ddb.send(new QueryCommand({
    TableName: NOTIFICATIONS_TABLE,
    IndexName: 'userId-index',
    KeyConditionExpression: 'userId = :userId',
    ExpressionAttributeValues: { ':userId': user.userId },
  }));
  return result.Items ?? [];
}

async function markNotificationRead(user, notificationId) {
  const notification = await ddb.send(new GetCommand({
    TableName: NOTIFICATIONS_TABLE,
    Key: { notificationId },
  }));
  if (!notification.Item) throw httpError(404, 'Notification not found');
  if (user.role !== 'admin' && notification.Item.userId !== user.userId) {
    throw httpError(403, 'Access denied');
  }
  await ddb.send(new UpdateCommand({
    TableName: NOTIFICATIONS_TABLE,
    Key: { notificationId },
    UpdateExpression: 'SET #status = :status',
    ExpressionAttributeNames: { '#status': 'status' },
    ExpressionAttributeValues: { ':status': 'read' },
  }));
  return { notificationId, status: 'read' };
}

async function getTask(taskId) {
  const result = await ddb.send(new GetCommand({ TableName: TASKS_TABLE, Key: { taskId } }));
  if (!result.Item) throw httpError(404, 'Task not found');
  return result.Item;
}

function authorizeTaskAccess(user, task) {
  if (user.role === 'admin') return;
  if (user.role === 'instructor' && task.createdBy === user.userId) return;
  if (user.role === 'intern' && task.assignedTo === user.userId) return;
  if (user.role === 'intern' && Array.isArray(task.assigneeIds) && task.assigneeIds.includes(user.userId)) return;
  if (user.role === 'intern' && Array.isArray(task.assignees) && task.assignees.some(a => a.userId === user.userId)) return;
  throw httpError(403, 'Access denied');
}

function requireRole(user, roles) {
  if (!roles.includes(user.role)) throw httpError(403, 'Insufficient role');
}

function httpError(statusCode, message) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function ok(body, statusCode = 200) {
  return json(body, statusCode);
}

function json(body, statusCode) {
  return {
    statusCode,
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'Content-Type,Authorization',
      'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS',
    },
    body: JSON.stringify(body),
  };
}
