import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../services/providers/speakers/speaker_models.dart';

Future<bool> ensureSpeakerModels(
  BuildContext context,
  SpeakerModels models,
) async {
  if (models.ready) return true;
  return await showDialog<bool>(
        context: context,
        builder: (_) => _SpeakerDownloadDialog(models),
      ) ??
      false;
}

class _SpeakerDownloadDialog extends StatefulWidget {
  const _SpeakerDownloadDialog(this.models);

  final SpeakerModels models;

  @override
  State<_SpeakerDownloadDialog> createState() => _SpeakerDownloadDialogState();
}

class _SpeakerDownloadDialogState extends State<_SpeakerDownloadDialog> {
  double? _progress;
  bool _failed = false;

  Future<void> _download() async {
    setState(() {
      _progress = 0;
      _failed = false;
    });
    try {
      await widget.models.prepare(
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.separateSpeakers),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _failed
              ? context.l10n.speakerModelsFailed
              : context.l10n.speakerModelsDownload,
        ),
        if (_progress != null) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _progress),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(context.l10n.cancel),
      ),
      if (_progress == null)
        TextButton(onPressed: _download, child: Text(context.l10n.ok)),
    ],
  );
}

class SpeakerNameDialog extends StatefulWidget {
  const SpeakerNameDialog({super.key, required this.name, required this.label});

  final String? name;
  final String label;

  @override
  State<SpeakerNameDialog> createState() => _SpeakerNameDialogState();
}

class _SpeakerNameDialogState extends State<SpeakerNameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.speakerRename),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 60,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(hintText: widget.label),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, _name.text),
        child: Text(context.l10n.save),
      ),
    ],
  );
}
