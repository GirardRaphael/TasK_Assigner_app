import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../models/attachment.dart';
import '../services/api_client.dart';
import '../theme.dart';

class AttachmentsScreen extends StatefulWidget {
  const AttachmentsScreen(
      {super.key,
      required this.taskId,
      required this.taskTitle,
      required this.api});

  final String taskId;
  final String taskTitle;
  final ApiClient api;

  @override
  State<AttachmentsScreen> createState() => _AttachmentsScreenState();
}

class _AttachmentsScreenState extends State<AttachmentsScreen> {
  late Future<List<TaskAttachment>> _future;
  bool _uploading = false;
  String? _uploadStatus;

  @override
  void initState() {
    super.initState();
    _future = widget.api.attachments(widget.taskId);
  }

  String _mimeFor(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'zip':
        return 'application/zip';
      case 'txt':
        return 'text/plain';
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'xls':
      case 'xlsx':
        return 'application/vnd.ms-excel';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _upload() async {
    final result =
        await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Impossible de lire le fichier.')));
      }
      return;
    }

    setState(() {
      _uploading = true;
      _uploadStatus = 'Obtention de l\'URL…';
    });

    try {
      final contentType = _mimeFor(file.extension);
      final attachment = await widget.api
          .createAttachmentUpload(widget.taskId, file.name, contentType);

      if (attachment.uploadUrl == null) {
        throw Exception('Pas d\'URL de téléversement reçue.');
      }

      setState(() => _uploadStatus = 'Envoi vers S3…');

      final uploadResponse = await http.put(
        Uri.parse(attachment.uploadUrl!),
        body: Uint8List.fromList(bytes),
        headers: {'Content-Type': contentType},
      );

      if (uploadResponse.statusCode >= 300) {
        throw Exception('Upload S3 échoué: ${uploadResponse.statusCode}');
      }

      setState(() {
        _future = widget.api.attachments(widget.taskId);
        _uploadStatus = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${file.name} téléversé avec succès.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
        setState(() => _uploadStatus = null);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  IconData _iconFor(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
        return Icons.image_rounded;
      case 'mp4':
      case 'mov':
        return Icons.video_file_rounded;
      case 'zip':
      case 'rar':
        return Icons.folder_zip_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _colorFor(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return AppTheme.red;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
        return AppTheme.green;
      case 'mp4':
      case 'mov':
        return AppTheme.violet;
      case 'zip':
      case 'rar':
        return AppTheme.amber;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pièces jointes'),
            Text(widget.taskTitle,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary),
                overflow: TextOverflow.ellipsis),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(
                () => _future = widget.api.attachments(widget.taskId)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploading ? null : _upload,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: _uploading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.upload_file_rounded, size: 18),
        label: Text(_uploading
            ? (_uploadStatus ?? 'Upload…')
            : 'Déposer un fichier'),
      ),
      body: FutureBuilder<List<TaskAttachment>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Erreur',
              subtitle: snapshot.error.toString(),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.attach_file_rounded,
              title: 'Aucune pièce jointe',
              subtitle:
                  'Appuyez sur le bouton pour déposer un fichier.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final att = items[i];
              final color = _colorFor(att.fileName);
              return AppCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_iconFor(att.fileName),
                            color: color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(att.fileName,
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary),
                                overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 3),
                            Text(
                              DateFormat('d MMM yyyy, HH:mm', 'fr')
                                  .format(att.createdAt.toLocal()),
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.download_rounded,
                          size: 18, color: AppTheme.textSecondary),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
