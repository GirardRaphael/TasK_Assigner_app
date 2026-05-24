# Architecture InternTask AI Cloud

## Schéma global

```
┌─────────────────────────────────────────────────────────┐
│                  Flutter Mobile App                      │
│  Login │ Dashboard │ Tasks │ AI Gen │ Comments │ Files  │
└──────────────────────────┬──────────────────────────────┘
                           │  HTTPS + JWT Bearer token
                           ▼
┌──────────────────────────────────────────────────────────┐
│                  Amazon Cognito                          │
│  User Pool: interntask-user-pool                        │
│  Groups: admin | instructor | intern                    │
│  SRP + email/password auth → access + id tokens        │
└──────────────────────────┬──────────────────────────────┘
                           │  JWT validated by Cognito Authorizer
                           ▼
┌──────────────────────────────────────────────────────────┐
│              API Gateway REST API                        │
│  Stage: prod                                            │
│  Cognito Authorizer: validates JWT on every request     │
│  CORS: OPTIONS method on every resource                 │
│  Routes: 17 méthodes HTTP                               │
└──────────────────────────┬──────────────────────────────┘
                           │  AWS_PROXY integration
                           ▼
┌──────────────────────────────────────────────────────────┐
│         AWS Lambda — interntask-api                      │
│  Runtime: Node.js 20.x                                  │
│  Handler unique: api/index.handler                      │
│  Role checks from JWT claims (cognito:groups)           │
│  Timeout: 30s                                           │
└──────┬──────────┬──────────┬──────────┬────────────────-┘
       │          │          │          │
       ▼          ▼          ▼          ▼
  ┌────────┐ ┌────────┐ ┌───────┐ ┌──────────┐
  │DynamoDB│ │   S3   │ │  SNS  │ │ Bedrock  │
  └────────┘ └────────┘ └───────┘ └──────────┘
       │          │
  ┌────────┐ ┌────────────────────────────────┐
  │CloudW. │ │  Presigned URL (15 min TTL)    │
  │  Logs  │ │  Flutter uploads directly to S3│
  └────────┘ └────────────────────────────────┘
```

## Flux d'authentification

```
Flutter                     Cognito                  Lambda
  │                            │                       │
  │ -- signIn(email, pass) --> │                       │
  │ <-- access_token (JWT) --- │                       │
  │                            │                       │
  │ -- GET /users/me ──────────────────────────────>  │
  │    Authorization: Bearer <token>                   │
  │                         <API GW validates token>   │
  │                                                    │
  │ <── { userId, role, ... } ─────────────────────── │
```

## Flux de génération IA

```
Instructor Flutter          API Gateway          Lambda            Bedrock
     │                          │                  │                 │
     │ POST /ai/generate-tasks  │                  │                 │
     │ { domain, level, ... } ──>                  │                 │
     │                          │ ─ requireRole ─> │                 │
     │                          │                  │ InvokeModel ─── >
     │                          │                  │  Claude 3 Haiku │
     │                          │                  │ <─ JSON tasks ──│
     │ <── { tasks: [...] } ────────────────────── │                 │
     │                          │                  │                 │
     │ [Review & edit in app]   │                  │                 │
     │ POST /tasks ─────────────>                  │                 │
     │ { source: "ai_generated" }                  │                 │
     │                          │ ─ createTask ──> │                 │
     │                          │                  │ DynamoDB.put    │
     │                          │                  │ notifyInternal  │
     │ <── { taskId, ... } ─────────────────────── │                 │
```

## Flux upload pièce jointe

```
Flutter                  Lambda                    S3
  │                         │                       │
  │ POST /tasks/{id}/       │                       │
  │   attachments           │                       │
  │ { fileName, type } ─── >│                       │
  │                         │ getSignedUrl(PUT) ─── >
  │                         │ <── presignedUrl ─────│
  │                         │ DynamoDB.put(meta)    │
  │ <── { uploadUrl } ───── │                       │
  │                         │                       │
  │ PUT {uploadUrl} ──────────────────────────────> │
  │ body: file bytes         │                       │
  │ (direct Flutter → S3)    │                       │
  │ <── 200 OK ──────────────────────────────────── │
```

## Modèle de sécurité

### Couche 1 — Cognito (réseau)
- Toutes les requêtes API Gateway exigent un token JWT valide.
- Les tokens non valides ou expirés retournent 401 avant d'atteindre Lambda.

### Couche 2 — Lambda (application)
- `claimsToUser()` extrait le rôle depuis `cognito:groups`.
- `requireRole()` bloque les actions non autorisées par rôle (403).
- `authorizeTaskAccess()` vérifie la propriété de chaque tâche accédée.
- Instructeur : ne peut assigner qu'à ses propres stagiaires (`instructorId`).
- Stagiaire : ne voit que ses tâches (`assignedTo == userId`).

### Couche 3 — IAM (infrastructure)
- Lambda n'a accès qu'aux tables DynamoDB nécessaires, au bucket S3, au topic SNS, et à Bedrock InvokeModel.
- S3 bucket : accès public entièrement bloqué.
- Chiffrement S3 AES256 at rest.
- URLs présignées expirent en 15 minutes.

## Tables DynamoDB et patterns d'accès

| Pattern | Table | Méthode | Index |
|---|---|---|---|
| Obtenir profil utilisateur | Users | GetItem | PK (userId) |
| Lister mes stagiaires (instructor) | Users | Scan + filter | — |
| Lister toutes mes tâches (intern) | Tasks | Query | assignedTo-index |
| Lister tâches créées (instructor) | Tasks | Query | createdBy-index |
| Lister toutes les tâches (admin) | Tasks | Scan | — |
| Commentaires d'une tâche | TaskComments | Query | taskId-index |
| Pièces jointes d'une tâche | Attachments | Query | taskId-index |
| Notifications d'un utilisateur | Notifications | Query | userId-index |

## Coût estimé (us-east-1, usage modéré)

| Service | Utilisation estimée | Coût mensuel |
|---|---|---|
| Lambda | 10 000 invocations/mois, 512 MB, 1s | ~$0.02 |
| DynamoDB | PAY_PER_REQUEST, faible trafic | ~$1-5 |
| API Gateway | 10 000 req/mois | ~$0.04 |
| S3 | 1 GB stockage | ~$0.02 |
| Cognito | 10 MAU (gratuit < 50 000) | $0 |
| CloudWatch | Logs 1 GB | ~$0.50 |
| Bedrock | 100 appels Claude 3 Haiku | ~$0.25 |
| SNS | 10 000 messages | ~$0.01 |
| **Total** | | **~$2-7/mois** |
