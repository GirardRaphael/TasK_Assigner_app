import 'package:flutter/material.dart';

import '../services/api_client.dart';
import 'ai_review_screen.dart';

class AiGenerateScreen extends StatefulWidget {
  const AiGenerateScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AiGenerateScreen> createState() => _AiGenerateScreenState();
}

class _AiGenerateScreenState extends State<AiGenerateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _internNameCtrl = TextEditingController();
  final _domainCtrl = TextEditingController(text: 'Cloud Computing');
  final _objectiveCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '4 heures');
  final _deliverableTypeCtrl =
      TextEditingController(text: 'Rapport + capture d\'écran');

  String _technicalLevel = 'Intermédiaire';
  int _week = 1;
  bool _loading = false;

  @override
  void dispose() {
    _internNameCtrl.dispose();
    _domainCtrl.dispose();
    _objectiveCtrl.dispose();
    _skillsCtrl.dispose();
    _durationCtrl.dispose();
    _deliverableTypeCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final tasks = await widget.api.generateTasks({
        'internName': _internNameCtrl.text.trim(),
        'domain': _domainCtrl.text.trim(),
        'technicalLevel': _technicalLevel,
        'internshipWeek': _week,
        'learningObjective': _objectiveCtrl.text.trim(),
        'targetedSkills': _skillsCtrl.text.trim(),
        'estimatedDuration': _durationCtrl.text.trim(),
        'deliverableType': _deliverableTypeCtrl.text.trim(),
      });
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AiReviewScreen(tasks: tasks, api: widget.api),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Générer des tâches avec l\'IA'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome,
                      color: theme.colorScheme.tertiary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Amazon Bedrock analysera le contexte et générera des propositions de tâches adaptées. '
                      'Vous pourrez les modifier avant de les assigner.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _Label('Contexte du stagiaire'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _internNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom du stagiaire',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _domainCtrl,
              decoration: const InputDecoration(
                labelText: 'Domaine technique',
                hintText: 'Cloud Computing, Développement web, Data…',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _technicalLevel,
              decoration: const InputDecoration(
                labelText: 'Niveau technique',
                border: OutlineInputBorder(),
              ),
              items: const [
                'Débutant',
                'Intermédiaire',
                'Avancé',
              ]
                  .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _technicalLevel = v ?? _technicalLevel),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text('Semaine de stage : $_week',
                      style: theme.textTheme.bodyMedium),
                ),
                Expanded(
                  flex: 2,
                  child: Slider(
                    value: _week.toDouble(),
                    min: 1,
                    max: 24,
                    divisions: 23,
                    label: 'Semaine $_week',
                    onChanged: (v) => setState(() => _week = v.round()),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            _Label('Objectifs pédagogiques'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _objectiveCtrl,
              decoration: const InputDecoration(
                labelText: 'Objectif d\'apprentissage',
                hintText: 'Pratiquer Terraform, déployer sur S3…',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _skillsCtrl,
              decoration: const InputDecoration(
                labelText: 'Compétences ciblées',
                hintText: 'IAM, S3, Lambda, DynamoDB…',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),
            _Label('Format du livrable'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _durationCtrl,
              decoration: const InputDecoration(
                labelText: 'Durée estimée',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deliverableTypeCtrl,
              decoration: const InputDecoration(
                labelText: 'Type de livrable',
                hintText: 'Rapport, code, capture, démonstration…',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _loading ? null : _generate,
              icon: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.auto_awesome),
              label: Text(
                  _loading ? 'Génération en cours…' : 'Générer les tâches'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold),
      );
}
