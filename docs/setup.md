# Guide de configuration pas à pas

## Prérequis

| Outil | Version minimale | Installation |
|---|---|---|
| Flutter SDK | 3.4.0 | https://docs.flutter.dev/get-started/install |
| Dart SDK | 3.4.0 | Inclus avec Flutter |
| Node.js | 20.x | https://nodejs.org |
| Terraform | 1.6.0 | https://developer.hashicorp.com/terraform/install |
| AWS CLI | 2.x | https://aws.amazon.com/cli |

## Étape 1 — Configurer AWS CLI

```bash
aws configure
# AWS Access Key ID: <votre-access-key>
# AWS Secret Access Key: <votre-secret-key>
# Default region name: us-east-1
# Default output format: json
```

Vérifier la configuration :
```bash
aws sts get-caller-identity
```

## Étape 2 — Activer Amazon Bedrock

1. Ouvrir la console AWS → Amazon Bedrock → Model access.
2. Cliquer sur **Manage model access**.
3. Cocher `Claude 3 Haiku` (Anthropic).
4. Soumettre la demande (généralement approuvée immédiatement).

## Étape 3 — Déployer l'infrastructure Terraform

```bash
cd lambda
npm install

cd ../terraform
terraform init
terraform plan     # Vérifier les ressources à créer
terraform apply    # Taper 'yes' pour confirmer
```

Durée estimée : 2-5 minutes.

Sauvegarder les outputs :
```bash
terraform output > ../docs/terraform-outputs.txt
```

## Étape 4 — Créer les utilisateurs Cognito

Remplacer `<POOL_ID>` par la valeur de `cognito_user_pool_id` dans les outputs.

```bash
POOL_ID="<cognito_user_pool_id>"

# ── Admin ──────────────────────────────────────────────────────────
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username admin@company.com \
  --user-attributes Name=email,Value=admin@company.com Name=name,Value="Admin Principal" \
  --temporary-password "TempPass@2024" \
  --message-action SUPPRESS

aws cognito-idp admin-set-user-password \
  --user-pool-id $POOL_ID \
  --username admin@company.com \
  --password "FinalPass@2024!" \
  --permanent

aws cognito-idp admin-add-user-to-group \
  --user-pool-id $POOL_ID \
  --username admin@company.com \
  --group-name admin

# ── Instructeur ────────────────────────────────────────────────────
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username instructor@company.com \
  --user-attributes Name=email,Value=instructor@company.com Name=name,Value="Marie Dupont" \
  --temporary-password "TempPass@2024" \
  --message-action SUPPRESS

aws cognito-idp admin-set-user-password \
  --user-pool-id $POOL_ID \
  --username instructor@company.com \
  --password "FinalPass@2024!" \
  --permanent

aws cognito-idp admin-add-user-to-group \
  --user-pool-id $POOL_ID \
  --username instructor@company.com \
  --group-name instructor

# ── Stagiaire ──────────────────────────────────────────────────────
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username intern@company.com \
  --user-attributes Name=email,Value=intern@company.com Name=name,Value="Jean Martin" \
  --temporary-password "TempPass@2024" \
  --message-action SUPPRESS

aws cognito-idp admin-set-user-password \
  --user-pool-id $POOL_ID \
  --username intern@company.com \
  --password "FinalPass@2024!" \
  --permanent

aws cognito-idp admin-add-user-to-group \
  --user-pool-id $POOL_ID \
  --username intern@company.com \
  --group-name intern
```

## Étape 5 — Associer le stagiaire à l'instructeur

Récupérer l'ID Cognito du stagiaire et de l'instructeur :
```bash
aws cognito-idp admin-get-user \
  --user-pool-id $POOL_ID \
  --username intern@company.com \
  --query 'Username'
```

Puis créer les profils applicatifs en appelant l'API avec les tokens Cognito.
L'association se fait via le champ `instructorId` lors du premier appel `POST /auth/profile`.

## Étape 6 — Configurer l'application Flutter

Copier `app_config.dart` et remplacer les valeurs par défaut, ou utiliser `--dart-define` :

```powershell
# Windows (PowerShell)
flutter run `
  --dart-define=API_BASE_URL=https://<api-id>.execute-api.us-east-1.amazonaws.com/prod `
  --dart-define=COGNITO_USER_POOL_ID=<pool-id> `
  --dart-define=COGNITO_CLIENT_ID=<client-id>
```

```bash
# macOS / Linux
flutter run \
  --dart-define=API_BASE_URL=https://<api-id>.execute-api.us-east-1.amazonaws.com/prod \
  --dart-define=COGNITO_USER_POOL_ID=<pool-id> \
  --dart-define=COGNITO_CLIENT_ID=<client-id>
```

## Étape 7 — Build de production

```bash
# Android APK
flutter build apk \
  --release \
  --dart-define=API_BASE_URL=https://<api-id>.execute-api.us-east-1.amazonaws.com/prod \
  --dart-define=COGNITO_USER_POOL_ID=<pool-id> \
  --dart-define=COGNITO_CLIENT_ID=<client-id>

# iOS (macOS seulement)
flutter build ios --release
```

## Mise à jour du code Lambda

Après toute modification de `lambda/api/index.js` :

```bash
cd terraform
terraform apply -target=aws_lambda_function.api
```

## Destruction de l'infrastructure

```bash
cd terraform
terraform destroy
```

> ⚠️ Cette commande supprime toutes les ressources AWS y compris les données DynamoDB et les fichiers S3.

## Vérification du déploiement

```bash
# Tester l'API (remplacer <TOKEN> par un JWT Cognito valide)
curl -H "Authorization: Bearer <TOKEN>" \
  https://<api-id>.execute-api.us-east-1.amazonaws.com/prod/users/me

# Vérifier les logs Lambda
aws logs tail /aws/lambda/interntask-api --follow
```
