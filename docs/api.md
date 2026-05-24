# Documentation API — InternTask AI Cloud

Toutes les routes API exigent un header d'autorisation Cognito :

```http
Authorization: Bearer <access_token>
Content-Type: application/json
```

---

## Profil utilisateur

### POST /auth/profile
Créer ou mettre à jour le profil applicatif de l'utilisateur connecté.

**Corps de la requête :**
```json
{
  "fullName": "Jean Martin",
  "department": "Cloud & DevOps",
  "instructorId": "<userId-instructeur>"
}
```

**Réponse 200 :**
```json
{
  "userId": "cognito-sub-uuid",
  "email": "intern@company.com",
  "fullName": "Jean Martin",
  "role": "intern",
  "department": "Cloud & DevOps",
  "instructorId": "instructor-sub-uuid",
  "createdAt": "2026-05-24T10:00:00.000Z",
  "updatedAt": "2026-05-24T10:00:00.000Z"
}
```

---

### GET /users/me
Retourner le profil de l'utilisateur connecté.
Si le profil n'existe pas encore dans DynamoDB, il est créé automatiquement.

**Réponse 200 :** Voir schéma profil ci-dessus.

---

### GET /users/interns
Lister les stagiaires. Rôles autorisés : `admin`, `instructor`.
- Admin : tous les stagiaires.
- Instructeur : uniquement ses stagiaires (`instructorId == userId`).

**Réponse 200 :**
```json
[
  {
    "userId": "abc123",
    "email": "intern@company.com",
    "fullName": "Jean Martin",
    "role": "intern",
    "department": "Cloud & DevOps",
    "instructorId": "def456"
  }
]
```

---

## Génération IA

### POST /ai/generate-tasks
Générer des propositions de tâches avec Amazon Bedrock. Rôles autorisés : `admin`, `instructor`.

**Corps de la requête :**
```json
{
  "internName": "Jean Martin",
  "domain": "Cloud Computing",
  "technicalLevel": "Débutant",
  "internshipWeek": 2,
  "learningObjective": "Comprendre IAM et les politiques de sécurité AWS",
  "targetedSkills": "IAM, S3, politiques JSON",
  "estimatedDuration": "3 heures",
  "deliverableType": "Rapport PDF + captures d'écran"
}
```

**Réponse 200 :**
```json
{
  "tasks": [
    {
      "title": "Créer et tester des politiques IAM sur S3",
      "description": "Créer un utilisateur IAM avec accès limité à un bucket S3...",
      "difficulty": "Débutant",
      "estimatedDuration": "3 heures",
      "deliverable": "Rapport PDF avec captures d'écran",
      "validationCriteria": [
        "Utilisateur IAM créé",
        "Politique JSON documentée",
        "Tests de permission effectués"
      ]
    }
  ]
}
```

> Les propositions ne sont jamais assignées automatiquement. L'instructeur doit les réviser et les soumettre via `POST /tasks`.

---

## Tâches

### POST /tasks
Créer une nouvelle tâche. Rôles autorisés : `admin`, `instructor`.

**Corps de la requête :**
```json
{
  "title": "Déployer une fonction Lambda",
  "description": "Créer et déployer une fonction Lambda Node.js...",
  "assignedTo": "intern-user-id",
  "priority": "Haute",
  "category": "Cloud",
  "deadline": "2026-06-10",
  "deliverable": "Code Lambda + captures CloudWatch",
  "validationCriteria": ["Fonction déployée", "Logs CloudWatch visibles"],
  "source": "manual"
}
```

`source` peut être `"manual"` ou `"ai_generated"`.

**Réponse 201 :**
```json
{
  "taskId": "uuid",
  "title": "Déployer une fonction Lambda",
  "status": "A faire",
  "createdAt": "2026-05-24T10:00:00.000Z",
  "updatedAt": "2026-05-24T10:00:00.000Z"
}
```

---

### GET /tasks
Lister les tâches selon le rôle :
- Admin : toutes les tâches.
- Instructeur : tâches qu'il a créées.
- Stagiaire : tâches qui lui sont assignées.

**Réponse 200 :** Array de tâches.

---

### GET /tasks/{taskId}
Détail d'une tâche. Accès restreint selon le rôle (ownership check).

**Réponse 200 :** Objet tâche complet.
**Réponse 403 :** Accès refusé.
**Réponse 404 :** Tâche introuvable.

---

### PUT /tasks/{taskId}
Modifier une tâche. Rôles autorisés : `admin`, `instructor` (propriétaire ou admin).

**Corps :** Champs à mettre à jour (même schéma que POST /tasks).

---

### PUT /tasks/{taskId}/status
Mettre à jour le statut. Tous les rôles, avec restrictions :
- Stagiaire : uniquement `A faire`, `En cours`, `Bloque`, `Soumis`.
- Instructeur/Admin : tous les statuts.

**Corps :**
```json
{ "status": "En cours" }
```

**Statuts valides :** `A faire` | `En cours` | `Bloque` | `Soumis` | `A corriger` | `Valide` | `En retard`

---

### DELETE /tasks/{taskId}
Supprimer une tâche. Rôle autorisé : `admin` uniquement.

**Réponse 200 :** `{ "deleted": true }`

---

## Commentaires

### POST /tasks/{taskId}/comments
Ajouter un commentaire. Tous les utilisateurs ayant accès à la tâche.

**Corps :**
```json
{ "message": "Bon travail ! Penser à documenter les étapes." }
```

**Réponse 201 :**
```json
{
  "commentId": "uuid",
  "taskId": "task-uuid",
  "authorId": "user-sub",
  "message": "Bon travail ! Penser à documenter les étapes.",
  "createdAt": "2026-05-24T10:00:00.000Z"
}
```

---

### GET /tasks/{taskId}/comments
Lister les commentaires d'une tâche.

**Réponse 200 :** Array de commentaires.

---

## Pièces jointes

### POST /tasks/{taskId}/attachments
Demander une URL présignée S3 pour l'upload.

**Corps :**
```json
{
  "fileName": "rapport-semaine2.pdf",
  "contentType": "application/pdf"
}
```

**Réponse 201 :**
```json
{
  "attachmentId": "uuid",
  "taskId": "task-uuid",
  "fileName": "rapport-semaine2.pdf",
  "s3Key": "task-id/uuid-rapport-semaine2.pdf",
  "uploadedBy": "user-sub",
  "createdAt": "2026-05-24T10:00:00.000Z",
  "uploadUrl": "https://s3.amazonaws.com/bucket/...?X-Amz-Signature=..."
}
```

Le client Flutter doit ensuite faire un `PUT` sur `uploadUrl` avec le contenu du fichier.
L'URL expire après **15 minutes**.

---

### GET /tasks/{taskId}/attachments
Lister les pièces jointes d'une tâche.

**Réponse 200 :** Array de pièces jointes (sans `uploadUrl`).

---

## Notifications

### POST /notifications/send
Envoyer une notification interne. Rôles autorisés : `admin`, `instructor`.

**Corps :**
```json
{
  "userId": "intern-user-sub",
  "taskId": "task-uuid",
  "title": "Rappel : rapport à rendre",
  "message": "N'oubliez pas de soumettre votre rapport avant vendredi."
}
```

---

### GET /notifications
Lister les notifications de l'utilisateur connecté.

**Réponse 200 :**
```json
[
  {
    "notificationId": "uuid",
    "userId": "user-sub",
    "taskId": "task-uuid",
    "title": "Nouvelle tâche assignée",
    "message": "Déployer une fonction Lambda",
    "status": "unread",
    "createdAt": "2026-05-24T10:00:00.000Z"
  }
]
```

---

### PUT /notifications/{notificationId}/read
Marquer une notification comme lue. L'utilisateur ne peut marquer que ses propres notifications.

**Réponse 200 :**
```json
{ "notificationId": "uuid", "status": "read" }
```

---

## Codes d'erreur

| Code | Signification |
|---|---|
| 400 | Données invalides |
| 401 | Token Cognito manquant ou invalide |
| 403 | Accès refusé (rôle ou ownership) |
| 404 | Ressource introuvable |
| 500 | Erreur interne Lambda |

---

## Tables DynamoDB

### interntask-users
| Clé | Type | Description |
|---|---|---|
| `userId` (PK) | String | Sub Cognito |
| `email` | String | Courriel |
| `fullName` | String | Nom complet |
| `role` | String | `admin` / `instructor` / `intern` |
| `cognitoSub` | String | Sub Cognito (= userId) |
| `department` | String | Département |
| `instructorId` | String | userId de l'instructeur (interns only) |

### interntask-tasks
| Clé | Type | Description |
|---|---|---|
| `taskId` (PK) | String | UUID |
| `title` | String | Titre |
| `description` | String | Description |
| `assignedTo` | String | userId du stagiaire (GSI) |
| `createdBy` | String | userId de l'instructeur (GSI) |
| `status` | String | Statut courant |
| `priority` | String | `Basse` / `Moyenne` / `Haute` |
| `category` | String | Catégorie |
| `deadline` | String | Date limite ISO 8601 |
| `source` | String | `manual` ou `ai_generated` |
| `deliverable` | String | Description du livrable |
| `validationCriteria` | List | Critères de validation |

GSI : `assignedTo-index`, `createdBy-index`

### interntask-comments
| Clé | Type | Description |
|---|---|---|
| `commentId` (PK) | String | UUID |
| `taskId` | String | taskId (GSI) |
| `authorId` | String | userId de l'auteur |
| `message` | String | Contenu du commentaire |

GSI : `taskId-index`

### interntask-attachments
| Clé | Type | Description |
|---|---|---|
| `attachmentId` (PK) | String | UUID |
| `taskId` | String | taskId (GSI) |
| `fileName` | String | Nom du fichier |
| `s3Key` | String | Clé S3 |
| `uploadedBy` | String | userId |

GSI : `taskId-index`

### interntask-notifications
| Clé | Type | Description |
|---|---|---|
| `notificationId` (PK) | String | UUID |
| `userId` | String | userId destinataire (GSI) |
| `taskId` | String | taskId concerné (optionnel) |
| `title` | String | Titre |
| `message` | String | Message |
| `status` | String | `unread` / `read` |

GSI : `userId-index`
