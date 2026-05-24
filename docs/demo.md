# Scénario de démonstration et liste de vérification

## Scénario complet

### Acteurs
- **Admin** : admin@company.com
- **Instructeur** : instructor@company.com (Marie Dupont)
- **Stagiaire** : intern@company.com (Jean Martin)

---

### Acte 1 — Connexion et configuration initiale

**Action 1.1** — L'admin se connecte.
- Ouvrir l'application Flutter.
- Saisir admin@company.com / mot de passe.
- → Tableau de bord Admin avec stats globales (0 tâches, 0 stagiaires).

**Action 1.2** — L'instructeur se connecte (autre appareil ou session).
- Saisir instructor@company.com / mot de passe.
- Premier `GET /users/me` → profil créé automatiquement dans DynamoDB.
- → Tableau de bord Instructeur vide.

**Action 1.3** — Le stagiaire se connecte.
- Saisir intern@company.com / mot de passe.
- → Tableau de bord Stagiaire vide.

---

### Acte 2 — Génération de tâches par IA

**Action 2.1** — L'instructeur génère des tâches avec l'IA.
- Tableau de bord Instructeur → bouton "IA" (vert).
- Remplir le formulaire :
  - Nom du stagiaire : Jean Martin
  - Domaine : Cloud Computing
  - Niveau : Débutant
  - Semaine de stage : 2
  - Objectif : Comprendre IAM et S3
  - Compétences ciblées : AWS IAM, S3, politiques de sécurité
  - Durée estimée : 3 heures
  - Livrable : Rapport + captures d'écran
- → Lambda appelle Bedrock.
- → 3-5 propositions de tâches générées.

**Action 2.2** — L'instructeur révise les propositions.
- Écran de révision : liste des tâches générées.
- Étendre la première tâche → lire description, livrable, critères.
- Modifier le titre si nécessaire → bouton "Modifier".
- Cliquer "Assigner" → formulaire de création pré-rempli.
- Sélectionner Jean Martin dans le dropdown.
- Choisir la date limite (dans 7 jours).
- Enregistrer.
- → Tâche créée dans DynamoDB avec `source: "ai_generated"`.
- → Notification envoyée au stagiaire.

---

### Acte 3 — Workflow côté stagiaire

**Action 3.1** — Le stagiaire voit la nouvelle tâche.
- Actualiser le tableau de bord.
- → 1 tâche "A faire" avec badge "IA".
- Voir la notification dans l'onglet Notifications.
- Marquer la notification comme lue.

**Action 3.2** — Le stagiaire démarre la tâche.
- Ouvrir le détail de la tâche.
- Changer le statut → "En cours".
- Ajouter un commentaire : "Je commence l'analyse des politiques IAM."

**Action 3.3** — Le stagiaire est bloqué.
- Changer le statut → "Bloqué".
- Ajouter un commentaire : "Je ne comprends pas la différence entre rôle et politique IAM."

**Action 3.4** — Le stagiaire dépose une pièce jointe.
- Depuis le détail → "Pièces jointes".
- Bouton "Déposer un fichier" → sélectionner un PDF.
- → Métadonnées enregistrées dans DynamoDB.
- → Fichier uploadé directement sur S3 via URL présignée.

**Action 3.5** — Le stagiaire soumet la tâche.
- Changer le statut → "Soumis".

---

### Acte 4 — Validation côté instructeur

**Action 4.1** — L'instructeur voit la tâche soumise.
- Tableau de bord : section "En attente de validation" affiche la tâche.

**Action 4.2** — L'instructeur ajoute un commentaire.
- Ouvrir le détail → "Commentaires".
- Écrire : "Bon travail ! Les captures sont claires. Vérifier la politique S3."

**Action 4.3** — L'instructeur demande une correction.
- Changer le statut → "A corriger".
- Le stagiaire reçoit une notification.

**Action 4.4** — Le stagiaire corrige et resoumet.
- Voir la notification "A corriger".
- Ouvrir le commentaire de l'instructeur.
- Déposer une nouvelle pièce jointe (version corrigée).
- Changer le statut → "Soumis".

**Action 4.5** — L'instructeur valide.
- Changer le statut → "Validé".
- Le stagiaire reçoit une notification de validation.

---

### Acte 5 — Tâche manuelle

**Action 5.1** — L'instructeur crée une tâche manuellement.
- Tableau de bord → bouton "Créer".
- Remplir : titre, description, stagiaire, priorité Haute, deadline.
- Enregistrer.

**Action 5.2** — L'instructeur envoie un rappel.
- Ouvrir le détail de la tâche.
- Icône notification → "Envoyer un rappel".
- → Notification créée pour le stagiaire.

---

### Acte 6 — Vue Admin

**Action 6.1** — L'admin voit les statistiques globales.
- Tableau de bord Admin : total tâches, stagiaires, générées par IA, en retard.
- Graphe de répartition par statut.

**Action 6.2** — L'admin supprime une tâche.
- Ouvrir le détail d'une tâche.
- Icône poubelle → Confirmer.
- → Tâche supprimée.

---

## Liste de vérification de test

### Authentification et sécurité
- [ ] Connexion admin → tableau de bord admin
- [ ] Connexion instructeur → tableau de bord instructeur
- [ ] Connexion stagiaire → tableau de bord stagiaire
- [ ] Token invalide → API retourne 401
- [ ] Stagiaire ne peut pas voir les tâches d'un autre stagiaire
- [ ] Stagiaire ne peut pas créer de tâche (403)
- [ ] Instructeur ne peut pas assigner à un stagiaire d'un autre instructeur
- [ ] Seul l'admin peut supprimer une tâche

### Gestion des tâches
- [ ] Créer une tâche manuelle → apparaît dans la liste
- [ ] Créer une tâche IA → badge "IA" visible
- [ ] Modifier une tâche (instructeur)
- [ ] Changer le statut (stagiaire : limité aux statuts autorisés)
- [ ] Changer le statut (instructeur : tous les statuts)
- [ ] Supprimer une tâche (admin uniquement)
- [ ] Tâche en retard → badge "En retard" visible

### IA Bedrock
- [ ] Formulaire de génération → appel Bedrock → propositions retournées
- [ ] Modifier une proposition avant assignation
- [ ] Assigner une proposition → formulaire pré-rempli

### Commentaires
- [ ] Ajouter un commentaire sur une tâche
- [ ] Les commentaires s'affichent dans l'ordre chronologique
- [ ] Un stagiaire ne peut commenter que ses propres tâches

### Pièces jointes
- [ ] Sélectionner un fichier → URL présignée obtenue
- [ ] Fichier uploadé sur S3 (vérifier dans la console AWS)
- [ ] Pièce jointe listée dans l'écran des attachements

### Notifications
- [ ] Nouvelle tâche assignée → notification reçue
- [ ] Statut "A corriger" → notification reçue
- [ ] Rappel envoyé par instructeur → notification reçue
- [ ] Marquer une notification comme lue

### Infrastructure
- [ ] Lambda logs dans CloudWatch
- [ ] DynamoDB tables créées avec GSI
- [ ] S3 bucket privé avec CORS configuré
- [ ] SNS topic créé
- [ ] Cognito groups : admin, instructor, intern
- [ ] IAM role Lambda avec moindre privilège

## Commandes de diagnostic

```bash
# Vérifier les logs Lambda
aws logs tail /aws/lambda/interntask-api --follow

# Lister les tâches dans DynamoDB
aws dynamodb scan --table-name interntask-tasks

# Lister les utilisateurs Cognito
aws cognito-idp list-users \
  --user-pool-id <pool-id> \
  --query 'Users[].{Username:Username,Status:UserStatus}'

# Vérifier les fichiers S3
aws s3 ls s3://<bucket-name>/

# Tester l'API directement
curl -X GET \
  -H "Authorization: Bearer <jwt-token>" \
  https://<api-id>.execute-api.us-east-1.amazonaws.com/prod/tasks
```
