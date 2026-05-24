import boto3
import uuid
from datetime import datetime, timedelta
from decimal import Decimal

dynamodb = boto3.resource('dynamodb', region_name='us-east-1')
table = dynamodb.Table('interntask-tasks')

instructor_id = '74c824a8-f0d1-7051-7f89-34ad4e2dab7a'
now = datetime.now()
now_iso = now.isoformat()

interns = {
    'alice':  {'id': '84784448-40a1-70d9-cf34-1bad14daa3fe', 'name': 'Alice Tremblay'},
    'bob':    {'id': '04984478-5001-70e0-b509-26f6d13fb620', 'name': 'Bob Gagnon'},
    'claire': {'id': '24c874f8-b001-7086-b744-815f9f6916c2', 'name': 'Claire Leblanc'},
    'david':  {'id': '74181438-a021-7006-2c7e-71dcdc6db7dd', 'name': 'David Morin'},
    'emma':   {'id': 'd4b8c4f8-e0f1-70f6-cd71-8f3075cfb88c', 'name': 'Emma Lavoie'},
    'jean':   {'id': '845844c8-80c1-704c-817f-9f790aa7668b', 'name': 'Jean Martin'},
}

def dl(days):
    return (now + timedelta(days=days)).strftime('%Y-%m-%d')

def mk(title, desc, members, status, priority, category, deadline_days, source='manual', deliverable='', criteria=None, project_type=None):
    assignee_list = [{'userId': m['id'], 'name': m['name'], 'taskRole': m.get('role', 'Assigné')} for m in members]
    assignee_ids = [m['id'] for m in members]
    pt = project_type or ('group' if len(members) > 1 else 'solo')
    return {
        'taskId': str(uuid.uuid4()),
        'title': title,
        'description': desc,
        'assignedTo': assignee_ids[0],
        'assignees': assignee_list,
        'assigneeIds': assignee_ids,
        'projectType': pt,
        'createdBy': instructor_id,
        'status': status,
        'priority': priority,
        'category': category,
        'deadline': dl(deadline_days),
        'deliverable': deliverable,
        'validationCriteria': criteria or [],
        'source': source,
        'createdAt': now_iso,
        'updatedAt': now_iso,
    }

tasks = [
    # ── Valide (8) ────────────────────────────────────────────────────────────
    mk('Déployer une API REST sur AWS Lambda',
       'Créer et déployer une API REST complète avec gestion des erreurs et authentification JWT.',
       [{'**id**': None, **interns['alice'], 'role': 'Développeur'}],
       'Valide', 'Haute', 'Cloud', -10,
       deliverable='Code source + documentation API',
       criteria=['API fonctionnelle', 'Tests unitaires > 80%', 'Documentation Swagger']),

    mk('Concevoir une base de données DynamoDB',
       'Modéliser et implémenter le schéma DynamoDB avec les index secondaires nécessaires.',
       [{'**id**': None, **interns['bob'], 'role': 'Analyste'}],
       'Valide', 'Moyenne', 'Cloud', -15,
       deliverable='Schéma DynamoDB + rapport d\'analyse',
       criteria=['Schéma validé', 'Indexes créés', 'Performance testée']),

    mk('Créer un tableau de bord React',
       'Développer un dashboard interactif avec graphiques et filtres dynamiques.',
       [{'**id**': None, **interns['claire'], 'role': 'Développeur'},
        {'**id**': None, **interns['david'], 'role': 'Designer'}],
       'Valide', 'Haute', 'Dev', -8,
       source='ai_generated',
       deliverable='Application React déployée',
       criteria=['Interface responsive', 'Graphiques fonctionnels', 'Tests E2E']),

    mk('Rédiger la documentation technique du projet',
       'Produire une documentation complète couvrant l\'architecture, les endpoints API et le guide de démarrage.',
       [{'**id**': None, **interns['emma'], 'role': 'Documentaliste'}],
       'Valide', 'Basse', 'Stage', -20,
       deliverable='Documentation PDF + wiki',
       criteria=['Couverture 100% endpoints', 'Guide de démarrage', 'Diagrammes architecture']),

    mk('Mettre en place le pipeline CI/CD',
       'Configurer GitHub Actions pour les tests automatiques, le build et le déploiement sur AWS.',
       [{'**id**': None, **interns['jean'], 'role': 'Développeur'}],
       'Valide', 'Haute', 'Cloud', -5,
       source='ai_generated',
       deliverable='Pipeline CI/CD opérationnel',
       criteria=['Build automatique', 'Tests automatiques', 'Déploiement staging']),

    mk('Analyser les performances de l\'application',
       'Effectuer des tests de charge, identifier les goulots d\'étranglement et proposer des optimisations.',
       [{'**id**': None, **interns['alice'], 'role': 'Testeur'},
        {'**id**': None, **interns['bob'], 'role': 'Analyste'}],
       'Valide', 'Moyenne', 'Data', -12,
       deliverable='Rapport de performance + recommandations',
       criteria=['Tests de charge réalisés', 'Rapport documenté', 'Optimisations proposées']),

    mk('Intégrer l\'authentification Cognito',
       'Implémenter le flux complet d\'authentification avec Amazon Cognito et gestion des sessions.',
       [{'**id**': None, **interns['david'], 'role': 'Développeur'}],
       'Valide', 'Haute', 'Cloud', -18,
       deliverable='Module d\'authentification',
       criteria=['Login/Logout fonctionnels', 'Refresh token', 'MFA optionnel']),

    mk('Créer les maquettes UI/UX de l\'application',
       'Concevoir les wireframes et prototypes haute fidélité de toutes les écrans de l\'application.',
       [{'**id**': None, **interns['claire'], 'role': 'Designer'}],
       'Valide', 'Moyenne', 'Design', -25,
       deliverable='Fichier Figma + guide de style',
       criteria=['Tous les écrans maquettés', 'Guide typographique', 'Palette de couleurs']),

    # ── En cours (5) ──────────────────────────────────────────────────────────
    mk('Développer le module de notifications push',
       'Implémenter les notifications en temps réel via AWS SNS et intégration mobile.',
       [{'**id**': None, **interns['emma'], 'role': 'Développeur'}],
       'En cours', 'Haute', 'Cloud', 14,
       deliverable='Module notifications fonctionnel',
       criteria=['Notifications reçues en temps réel', 'Gestion des erreurs']),

    mk('Migrer la base de données vers PostgreSQL',
       'Planifier et exécuter la migration des données de MongoDB vers PostgreSQL avec zéro downtime.',
       [{'**id**': None, **interns['jean'], 'role': 'Développeur'},
        {'**id**': None, **interns['alice'], 'role': 'Chef de projet'}],
       'En cours', 'Haute', 'Data', 7,
       source='ai_generated',
       deliverable='Base de données migrée + rapport',
       criteria=['Migration sans perte de données', 'Tests de régression', 'Rollback testé']),

    mk('Configurer la surveillance CloudWatch',
       'Mettre en place les tableaux de bord, alarmes et logs CloudWatch pour l\'ensemble de l\'infrastructure.',
       [{'**id**': None, **interns['bob'], 'role': 'Analyste'}],
       'En cours', 'Moyenne', 'Cloud', 10,
       deliverable='Dashboard CloudWatch + runbook',
       criteria=['Alarmes configurées', 'Dashboard opérationnel']),

    mk('Développer l\'API de gestion des utilisateurs',
       'Créer les endpoints CRUD complets pour la gestion des profils utilisateurs avec validation.',
       [{'**id**': None, **interns['claire'], 'role': 'Développeur'}],
       'En cours', 'Haute', 'Dev', 5,
       deliverable='API utilisateurs documentée',
       criteria=['CRUD complet', 'Validation des entrées', 'Tests unitaires']),

    mk('Créer les rapports analytiques hebdomadaires',
       'Développer un système automatisé de génération de rapports avec visualisations de données.',
       [{'**id**': None, **interns['david'], 'role': 'Analyste'},
        {'**id**': None, **interns['emma'], 'role': 'Développeur'},
        {'**id**': None, **interns['bob'], 'role': 'Designer'}],
       'En cours', 'Moyenne', 'Data', 21,
       source='ai_generated',
       deliverable='Système de rapports automatisés',
       criteria=['Rapports générés automatiquement', 'Visualisations', 'Export PDF']),

    # ── En retard (3, past deadline, status=En retard) ────────────────────────
    mk('Optimiser les requêtes SQL critiques',
       'Analyser et optimiser les 10 requêtes les plus lentes de l\'application de production.',
       [{'**id**': None, **interns['alice'], 'role': 'Analyste'}],
       'En retard', 'Haute', 'Data', -7,
       deliverable='Rapport d\'optimisation',
       criteria=['Temps de réponse réduit de 50%', 'Index ajoutés', 'Rapport documenté']),

    mk('Implémenter le système de cache Redis',
       'Mettre en place Redis pour le cache des sessions et des données fréquemment consultées.',
       [{'**id**': None, **interns['jean'], 'role': 'Développeur'}],
       'En retard', 'Haute', 'Cloud', -3,
       deliverable='Cache Redis opérationnel',
       criteria=['Cache hit rate > 80%', 'Invalidation correcte', 'Monitoring actif']),

    mk('Rédiger les tests d\'intégration',
       'Écrire une suite complète de tests d\'intégration couvrant tous les flux critiques.',
       [{'**id**': None, **interns['claire'], 'role': 'Testeur'},
        {'**id**': None, **interns['david'], 'role': 'Testeur'}],
       'En retard', 'Moyenne', 'Dev', -2,
       source='ai_generated',
       deliverable='Suite de tests + rapport de couverture',
       criteria=['Couverture > 75%', 'Tests CI intégrés', 'Rapport de couverture']),

    # ── A faire (4) ───────────────────────────────────────────────────────────
    mk('Implémenter la gestion des fichiers S3',
       'Créer le module complet de gestion des fichiers : upload, download, suppression avec URLs présignées.',
       [{'**id**': None, **interns['emma'], 'role': 'Développeur'}],
       'A faire', 'Moyenne', 'Cloud', 20,
       deliverable='Module S3 fonctionnel',
       criteria=['Upload multipart', 'URLs présignées', 'Gestion des accès']),

    mk('Concevoir l\'architecture microservices',
       'Définir et documenter l\'architecture de migration vers les microservices avec schéma de communication.',
       [{'**id**': None, **interns['alice'], 'role': 'Chef de projet'},
        {'**id**': None, **interns['bob'], 'role': 'Analyste'}],
       'A faire', 'Haute', 'Cloud', 30,
       source='ai_generated',
       deliverable='Document d\'architecture + diagrammes',
       criteria=['Architecture documentée', 'Schémas de communication', 'Plan de migration']),

    mk('Développer le module de facturation',
       'Intégrer Stripe pour la gestion des abonnements et la facturation automatique.',
       [{'**id**': None, **interns['david'], 'role': 'Développeur'}],
       'A faire', 'Haute', 'Dev', 25,
       deliverable='Module facturation opérationnel',
       criteria=['Paiements fonctionnels', 'Webhooks configurés', 'Factures générées']),

    mk('Réaliser l\'audit de sécurité',
       'Effectuer un audit complet de sécurité : OWASP Top 10, vulnérabilités, et rapport de remédiation.',
       [{'**id**': None, **interns['jean'], 'role': 'Analyste'}],
       'A faire', 'Haute', 'Stage', 14,
       deliverable='Rapport d\'audit de sécurité',
       criteria=['OWASP Top 10 vérifié', 'Vulnérabilités documentées', 'Plan de remédiation']),

    # ── Soumis (3) ────────────────────────────────────────────────────────────
    mk('Configurer Terraform pour l\'infrastructure',
       'Écrire les fichiers Terraform pour automatiser le provisionnement de toute l\'infrastructure AWS.',
       [{'**id**': None, **interns['bob'], 'role': 'Développeur'}],
       'Soumis', 'Haute', 'Cloud', -1,
       source='ai_generated',
       deliverable='Modules Terraform + documentation',
       criteria=['Infrastructure as Code complète', 'Environnements dev/prod', 'README détaillé']),

    mk('Développer le chatbot d\'assistance',
       'Créer un chatbot alimenté par LLM pour assister les utilisateurs dans leur navigation.',
       [{'**id**': None, **interns['claire'], 'role': 'Développeur'},
        {'**id**': None, **interns['emma'], 'role': 'Designer'}],
       'Soumis', 'Moyenne', 'Dev', 2,
       source='ai_generated',
       deliverable='Chatbot intégré + documentation',
       criteria=['Réponses pertinentes', 'Intégration UI', 'Fallback humain']),

    mk('Mettre en place le monitoring applicatif',
       'Intégrer Datadog/OpenTelemetry pour le tracing distribué et les métriques applicatives.',
       [{'**id**': None, **interns['alice'], 'role': 'Analyste'}],
       'Soumis', 'Moyenne', 'Cloud', 3,
       deliverable='Dashboard monitoring + alertes',
       criteria=['Traces distribuées', 'Métriques personnalisées', 'Alertes configurées']),

    # ── A corriger (2) ────────────────────────────────────────────────────────
    mk('Refactoriser le module d\'authentification',
       'Nettoyer et refactoriser le code d\'authentification pour améliorer la lisibilité et la testabilité.',
       [{'**id**': None, **interns['david'], 'role': 'Développeur'}],
       'A corriger', 'Moyenne', 'Dev', 8,
       deliverable='Code refactorisé + tests',
       criteria=['Couverture tests 90%', 'Code coverage', 'Documentation mise à jour']),

    mk('Créer la landing page marketing',
       'Concevoir et développer la landing page avec animations, SEO optimisé et formulaire de contact.',
       [{'**id**': None, **interns['emma'], 'role': 'Designer'},
        {'**id**': None, **interns['jean'], 'role': 'Développeur'}],
       'A corriger', 'Haute', 'Design', 6,
       source='ai_generated',
       deliverable='Landing page déployée',
       criteria=['Score Lighthouse > 90', 'SEO optimisé', 'Formulaire fonctionnel']),

    # ── Bloque (2) ────────────────────────────────────────────────────────────
    mk('Intégrer le système de paiement mobile',
       'Implémenter Apple Pay et Google Pay dans l\'application mobile via Stripe.',
       [{'**id**': None, **interns['bob'], 'role': 'Développeur'}],
       'Bloque', 'Haute', 'Dev', 18,
       deliverable='Paiement mobile fonctionnel',
       criteria=['Apple Pay intégré', 'Google Pay intégré', 'Tests sur vrais appareils']),

    mk('Déployer sur environnement multi-région',
       'Configurer le déploiement AWS multi-région avec failover automatique et réplication des données.',
       [{'**id**': None, **interns['alice'], 'role': 'Chef de projet'},
        {'**id**': None, **interns['claire'], 'role': 'Développeur'},
        {'**id**': None, **interns['david'], 'role': 'Analyste'}],
       'Bloque', 'Haute', 'Cloud', 35,
       source='ai_generated',
       deliverable='Infrastructure multi-région opérationnelle',
       criteria=['Failover < 30s', 'Réplication des données', 'Tests de bascule']),

    # ── Bonus overdue tasks with En cours status ──────────────────────────────
    mk('Implémenter le module d\'export des données',
       'Créer un système d\'export en CSV, Excel et PDF pour tous les rapports de l\'application.',
       [{'**id**': None, **interns['jean'], 'role': 'Développeur'}],
       'En cours', 'Basse', 'Data', -5,
       deliverable='Module d\'export multi-format',
       criteria=['Export CSV', 'Export Excel', 'Export PDF']),

    mk('Optimiser le bundle frontend',
       'Réduire la taille du bundle JavaScript de 40% via code splitting et lazy loading.',
       [{'**id**': None, **interns['emma'], 'role': 'Développeur'}],
       'En cours', 'Moyenne', 'Dev', -1,
       deliverable='Bundle optimisé + rapport de performance',
       criteria=['Bundle réduit de 40%', 'Lazy loading implémenté', 'Score Lighthouse > 85']),
]

# Fix member dicts (remove the placeholder key)
def clean_member(m):
    return {k: v for k, v in m.items() if k != '**id**'}

print(f"Creating {len(tasks)} tasks...")
success = 0
for task in tasks:
    # Clean up any leftover placeholder keys
    task['assignees'] = [{k: v for k, v in a.items() if k != '**id**'} for a in task['assignees']]
    try:
        table.put_item(Item=task)
        success += 1
        print(f"  OK {task['status']:12s} | {task['projectType']:6s} | {task['title'][:50]}")
    except Exception as e:
        print(f"  FAIL: {task['title']}: {e}")

print(f"\nDone: {success}/{len(tasks)} tasks created successfully.")
