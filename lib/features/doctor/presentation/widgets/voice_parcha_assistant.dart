import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Abstraction around speech recognition so widget tests can exercise dictation safely.
abstract class SpeechInputAdapter {
  Future<bool> initialize();
  Future<void> startListening({required ValueChanged<String> onResult});
  Future<void> stopListening();
}

class DeviceSpeechInputAdapter implements SpeechInputAdapter {
  DeviceSpeechInputAdapter({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;

  @override
  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      _initialized = await _speech.initialize();
      return _initialized;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> startListening({required ValueChanged<String> onResult}) async {
    final ready = await initialize();
    if (!ready) return;
    await _speech.listen(
      onResult: (result) => onResult(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: 'en_IN',
        listenMode: ListenMode.dictation,
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    await _speech.stop();
  }
}

/// Hinglish Voice-to-Text assistant backed by `POST /api/v1/prescriptions/parse-voice`.
///
/// Requires explicit clinician review and confirmation before modifying prescription fields.
class VoiceParchaAssistant extends StatefulWidget {
  const VoiceParchaAssistant({
    super.key,
    required this.transcriptController,
    required this.isParsing,
    required this.pendingParsed,
    required this.parseError,
    required this.onParseTranscript,
    required this.onApproveApply,
    required this.onDiscardParsed,
    this.speechAdapter,
  });

  final TextEditingController transcriptController;
  final bool isParsing;
  final ParsedVoicePrescription? pendingParsed;
  final String? parseError;
  final ValueChanged<String> onParseTranscript;
  final ValueChanged<ParsedVoicePrescription> onApproveApply;
  final VoidCallback onDiscardParsed;
  final SpeechInputAdapter? speechAdapter;

  @override
  State<VoiceParchaAssistant> createState() => _VoiceParchaAssistantState();
}

class _VoiceParchaAssistantState extends State<VoiceParchaAssistant> {
  late final SpeechInputAdapter _speech =
      widget.speechAdapter ?? DeviceSpeechInputAdapter();
  bool _isListening = false;
  String? _micError;

  @override
  void dispose() {
    if (_isListening) {
      _speech.stopListening();
    }
    super.dispose();
  }

  Future<void> _toggleMic() async {
    setState(() => _micError = null);
    if (_isListening) {
      await _speech.stopListening();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize();
    if (!available) {
      if (mounted) {
        setState(
          () => _micError =
              'Microphone speech recognition is unavailable. Type or paste Hinglish dictation below.',
        );
      }
      return;
    }

    if (mounted) setState(() => _isListening = true);
    await _speech.startListening(
      onResult: (words) {
        if (!mounted) return;
        widget.transcriptController.text = words;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final parsed = widget.pendingParsed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CareSyncCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  const Icon(
                    LucideIcons.mic,
                    size: 16,
                    color: AppColors.deepMineral,
                  ),
                  Text(
                    'Hinglish Voice Dictation',
                    style: textTheme.titleMedium,
                  ),
                  const AppStatusBadge(
                    label: 'Clinician Review Required',
                    tone: StatusBadgeTone.champagne,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Dictate or type clinical instructions in Hinglish. Parsed suggestions will always require your explicit review before applying.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: widget.transcriptController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'e.g. Bukhar 3 din se, Paracetamol 650mg din mein 2 baar 5 din aur CBC test',
                ),
              ),
              if (_micError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _micError!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.warning),
                ),
              ],
              if (widget.parseError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  widget.parseError!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncButton(
                      label: _isListening ? 'Stop Mic' : 'Dictate',
                      icon: _isListening
                          ? Icons.stop_circle_outlined
                          : Icons.mic_none_rounded,
                      variant: _isListening
                          ? CareSyncButtonVariant.accent
                          : CareSyncButtonVariant.outline,
                      onPressed: widget.isParsing ? null : _toggleMic,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncButton(
                      label: 'Parse Hinglish AI',
                      icon: LucideIcons.sparkles,
                      isLoading: widget.isParsing,
                      onPressed: () => widget.onParseTranscript(
                        widget.transcriptController.text,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (parsed != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          CareSyncCard(
            backgroundColor: AppColors.sandSurface,
            borderColor: AppColors.champagne,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.fact_check_outlined,
                      size: 18,
                      color: AppColors.deepMineral,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI-Parsed Suggestions — Review Before Applying',
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (parsed.chiefComplaints.isNotEmpty)
                  _PreviewRow(
                    label: 'Complaints',
                    value: parsed.chiefComplaints.join(', '),
                  ),
                if (parsed.diagnosis != null)
                  _PreviewRow(label: 'Diagnosis', value: parsed.diagnosis!),
                if (parsed.medicines.isNotEmpty)
                  _PreviewRow(
                    label: 'Medicines',
                    value: parsed.medicines
                        .map((m) => [m.name, m.dosage, m.frequency].whereType<String>().join(' · '))
                        .join('\n'),
                  ),
                if (parsed.labTests.isNotEmpty)
                  _PreviewRow(
                    label: 'Lab Tests',
                    value: parsed.labTests.map((t) => t.testName).join(', '),
                  ),
                if (parsed.notes != null)
                  _PreviewRow(label: 'Notes', value: parsed.notes!),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CareSyncButton(
                        label: 'Discard',
                        variant: CareSyncButtonVariant.outline,
                        onPressed: widget.onDiscardParsed,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: CareSyncButton(
                        label: 'Approve & Apply',
                        icon: Icons.check_circle_outline_rounded,
                        onPressed: () => widget.onApproveApply(parsed),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(color: AppColors.forest),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodySmall?.copyWith(color: AppColors.charcoal),
            ),
          ),
        ],
      ),
    );
  }
}
