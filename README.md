# InternTask AI Cloud

Application Flutter intelligente de gestion des tâches de stage sur AWS.

## Vue d'ensemble

InternTask AI Cloud permet à des instructeurs d'assigner, suivre et valider des tâches de stage pour leurs stagiaires, avec génération automatique de tâches par IA (Amazon Bedrock) et notifications en temps réel.

## Architecture

```
Flutter (mobile)
    │  email + password
    ▼
Amazon Cognito User Pool
    │  JWT access token
    ▼
API Gateway REST + Cognito Authorizer
    │
    ▼
AWS Lambda Node.js (handler unique)
    ├── DynamoDB ── Users, Tasks, TaskComments, Attachments, Notifications
    ├── Amazon Bedrock ── Génération de tâches par IA
    ├── Amazon S3 ── Pièces jointes (URL présignées)
    ├── Amazon SNS ── Notifications applicatives
    └── CloudWatch Logs ── Journaux Lambda
```

## Rôles et accès

| Fonctionnalité | Admin | Instructeur | Stagiaire |
|---|:---:|:---:|:---:|
| Voir toutes les tâches | ✅ | — | — |
| Voir ses tâches créées | ✅ | ✅ | — |
| Voir ses tâches assignées | ✅ | ✅ | ✅ |
| Créer une tâche | ✅ | ✅ | — |
| Générer avec IA | ✅ | ✅ | — |
| Modifier une tâche | ✅ | ✅ | — |
| Supprimer une tâche | ✅ | — | — |
| Mettre à jour le statut | ✅ | ✅ | Partiel |
| Commenter | ✅ | ✅ | ✅ |
| Déposer une pièce jointe | ✅ | ✅ | ✅ |
| Envoyer des rappels | ✅ | ✅ | — |
| Gérer les utilisateurs | ✅ | — | — |

## Prérequis

- Flutter SDK >= 3.4.0
- Node.js >= 20
- Terraform >= 1.6.0
- AWS CLI configuré (`aws configure`)
- Accès Bedrock activé pour le modèle `anthropic.claude-3-haiku-20240307-v1:0` en us-east-1

## Structure du projet

```
lib/                      Application Flutter
  main.dart               Point d'entrée
  app_config.dart         Configuration (URL API, Cognito IDs)
  models/                 Modèles de données
    task.dart
    user_profile.dart
    comment.dart
    attachment.dart
    notification_item.dart
  services/               Services réseau
    auth_service.dart     Authentification Cognito
    api_client.dart       Client HTTP API Gateway
  screens/                Écrans de l'application
    login_screen.dart
    home_router.dart      Navigation par rôle
    admin_dashboard.dart
    instructor_dashboard.dart
    intern_dashboard.dart
    task_list_screen.dart
    task_detail_screen.dart
    create_task_screen.dart
    ai_generate_screen.dart
    ai_review_screen.dart
    comments_screen.dart
    attachments_screen.dart
    notifications_screen.dart
    profile_screen.dart

lambda/
  api/
    index.js              Handler Lambda unique (toutes les routes)
  package.json

terraform/
  provider.tf
  variables.tf
  cognito.tf
  api_gateway.tf
  lambda.tf
  dynamodb.tf
  s3.tf
  sns.tf
  iam.tf
  cloudwatch.tf
  bedrock.tf
  outputs.tf

docs/
  architecture.md
  api.md
  setup.md
  demo.md
```

## Déploiement rapide

### 1. Backend AWS

```powershell
# Installer les dépendances Lambda
cd lambda
npm install

# Initialiser et déployer l'infrastructure
cd ..\terraform
terraform init
terraform apply -auto-approve

# Récupérer les outputs
terraform output
```

### 2. Créer des utilisateurs Cognito

```bash
POOL_ID=$(terraform output -raw cognito_user_pool_id)

# Créer un admin
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username admin@example.com \
  --temporary-password "Temp@12345"

aws cognito-idp admin-add-user-to-group \
  --user-pool-id $POOL_ID \
  --username admin@example.com \
  --group-name admin

# Créer un instructeur
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username instructor@example.com \
  --temporary-password "Temp@12345"

aws cognito-idp admin-add-user-to-group \
  --user-pool-id $POOL_ID \
  --username instructor@example.com \
  --group-name instructor

# Créer un stagiaire
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username intern@example.com \
  --temporary-password "Temp@12345"

aws cognito-idp admin-add-user-to-group \
  --user-pool-id $POOL_ID \
  --username intern@example.com \
  --group-name intern
```

### 3. Application Flutter

```powershell
flutter pub get

flutter run `
  --dart-define=API_BASE_URL=https://<your-api-id>.execute-api.us-east-1.amazonaws.com/prod `
  --dart-define=COGNITO_USER_POOL_ID=<your-pool-id> `
  --dart-define=COGNITO_CLIENT_ID=<your-client-id>
```

## Déploiement actuel

```
api_gateway_url             = "https://6qsf2fp0x1.execute-api.us-east-1.amazonaws.com/prod"
attachments_bucket_name     = "interntask-attachments-20260524162456037700000001"
cognito_user_pool_client_id = "qjcaedpuanrn6ku80h13d0ov1"
cognito_user_pool_id        = "us-east-1_3mVb6QZrD"
sns_topic_arn               = "arn:aws:sns:us-east-1:132285727514:interntask-notifications"
tasks_table_name            = "interntask-tasks"
```

Commande Flutter pour ce déploiement :

```powershell
flutter run `
  --dart-define=API_BASE_URL=https://6qsf2fp0x1.execute-api.us-east-1.amazonaws.com/prod `
  --dart-define=COGNITO_USER_POOL_ID=us-east-1_3mVb6QZrD `
  --dart-define=COGNITO_CLIENT_ID=qjcaedpuanrn6ku80h13d0ov1
```

## Sécurité

- Toutes les routes API exigent un token JWT Cognito valide.
- Le contrôle d'accès par rôle est appliqué dans Lambda à partir des claims Cognito.
- Un stagiaire ne voit que ses propres tâches (`assignedTo == sub`).
- Un instructeur ne peut assigner qu'à ses propres stagiaires (`instructorId == instructor.userId`).
- Seul l'admin peut supprimer une tâche.
- Le bucket S3 est privé (accès public bloqué, chiffrement AES256).
- Les URLs présignées S3 expirent après 15 minutes.
- Les politiques IAM Lambda respectent le principe du moindre privilège.

## Statuts des tâches

| Statut | Description |
|---|---|
| A faire | Tâche assignée, non démarrée |
| En cours | Stagiaire en train de travailler |
| Bloque | Stagiaire bloqué, besoin d'aide |
| Soumis | Stagiaire a soumis pour validation |
| A corriger | Instructeur a demandé des corrections |
| Valide | Tâche validée par l'instructeur |
| En retard | Échéance dépassée |

## Génération IA

1. L'instructeur ouvre le formulaire de génération IA.
2. Saisit le contexte : domaine, niveau, semaine, objectifs.
3. Lambda appelle Amazon Bedrock (Claude 3 Haiku).
4. Les propositions de tâches sont retournées à Flutter.
5. L'instructeur révise et modifie chaque tâche.
6. Il assigne la tâche à un stagiaire via le formulaire de création.
7. Le stagiaire reçoit une notification.
