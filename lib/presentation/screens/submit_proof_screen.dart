import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/formatters.dart';
import '../../core/image_hash.dart';
import '../../core/ocr/ocr.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';
import '../widgets/countdown.dart';

/// Submit-a-screenshot proof form for a posted mission.
class SubmitProofScreen extends ConsumerStatefulWidget {
  /// Creates the submit proof screen.
  const SubmitProofScreen({super.key, required this.missionId});

  /// Mission id.
  final String missionId;

  /// Route path.
  static String route(String missionId) => '/mission/$missionId/proof';

  @override
  ConsumerState<SubmitProofScreen> createState() => _SubmitProofScreenState();
}

class _SubmitProofScreenState extends ConsumerState<SubmitProofScreen> {
  final TextEditingController _viewsController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  XFile? _proofImage;
  String? _imageHash;
  String? _ocrText;
  bool _ocrBusy = false;
  bool _confirmPosted = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _viewsController.dispose();
    super.dispose();
  }

  int? get _views => int.tryParse(_viewsController.text.trim());

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(source: source, imageQuality: 70, maxWidth: 1600);
      if (file == null || !mounted) {
        return;
      }
      setState(() {
        _proofImage = file;
        _ocrText = null;
        _imageHash = null;
        _ocrBusy = true;
      });
      String? hash;
      try {
        final Uint8List bytes = await file.readAsBytes();
        hash = perceptualHash(bytes);
      } catch (_) {
        hash = null;
      }
      String? text;
      if (!kIsWeb && file.path.isNotEmpty) {
        text = await ProofOcr.extractText(file.path);
      }
      if (mounted) {
        setState(() {
          _imageHash = hash;
          _ocrText = text;
          _ocrBusy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _ocrBusy = false);
        showSapError(context, const FormatException('Could not open the camera/gallery. You can still submit with the views count.'));
      }
    }
  }

  Future<void> _submit(Mission mission) async {
    final int? views = _views;
    if (views == null || views <= 0) {
      showSapError(context, const FormatException('Enter the number of views shown in your screenshot.'));
      return;
    }
    if (!_confirmPosted) {
      showSapError(context, const FormatException('Tick the confirmation box to continue.'));
      return;
    }
    if (_proofImage == null) {
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('No screenshot attached'),
          content: const Text(
            'WhatsPAY-style missions pay on screenshot proof. You can submit the views count now for this demo, but in production a screenshot is required.',
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Add screenshot')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Submit anyway')),
          ],
        ),
      );
      if (proceed != true) {
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final ProofOutcome outcome = await ref.read(appControllerProvider.notifier).submitProof(
            missionId: mission.id,
            views: views,
            proofImagePath: _proofImage?.path,
            ocrText: _ocrText,
            imageHash: _imageHash,
          );
      if (!mounted) {
        return;
      }
      final bool approved = outcome.isApproved;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => AlertDialog(
          icon: Text(approved ? '✅' : '🕵️', style: const TextStyle(fontSize: 40)),
          title: Text(approved ? 'Proof verified!' : 'Proof under review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                approved
                    ? '${SapMoney.leones(outcome.earnings)} has been added to your wallet for $views verified views. Withdraw it anytime via Orange Money or AfriMoney.'
                    : 'Your screenshot passed the automatic checks we could run, but a few things need a human look before payment. You will hear back within 24 hours.',
              ),
              if (outcome.flags.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                for (final String flag in outcome.flags)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text('• $flag', style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                  ),
              ],
            ],
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.go('/');
              },
              child: const Text('Back to home'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        showSapError(context, error);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = ref.watch(appControllerProvider);
    Mission? mission;
    for (final Mission candidate in state.missions) {
      if (candidate.id == widget.missionId) {
        mission = candidate;
      }
    }
    if (mission == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Submit proof')),
        body: const EmptyState(icon: Icons.search_off, title: 'Mission not found', message: 'This mission is no longer available.'),
      );
    }
    final Mission current = mission;
    final int? views = _views;
    final double expected = views != null && views > 0 ? current.earningsForViews(views) : 0;
    final String code = current.effectiveCode;
    bool? codeFound;
    bool? viewsFound;
    if (_ocrText != null) {
      final String normalised = _ocrText!.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
      codeFound = normalised.contains(code.replaceAll('-', '').substring(3));
      viewsFound = views != null && normalised.contains('$views');
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Submit proof')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(current.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(current.businessName, style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 12),
          if (current.proofDeadline != null) ...<Widget>[
            Card(
              color: const Color(0xFFFFF3E0),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: CountdownLabel(deadline: current.proofDeadline!),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Card(
            color: const Color(0xFFE8F5E9),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF064E2A)),
                      const SizedBox(width: 6),
                      const Text('Verification checks', style: TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your screenshot must show the mission code $code and the views count.',
                    style: TextStyle(color: Colors.grey.shade800, height: 1.4),
                  ),
                  if (_proofImage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    if (_ocrBusy)
                      const Text('Reading screenshot…', style: TextStyle(fontWeight: FontWeight.w600))
                    else ...<Widget>[
                      _CheckLine(
                        ok: codeFound,
                        label: codeFound == null
                            ? 'Mission code check (OCR unavailable on this device)'
                            : (codeFound ? 'Mission code $code found' : 'Mission code $code NOT found'),
                      ),
                      _CheckLine(
                        ok: viewsFound,
                        label: viewsFound == null
                            ? 'Views count check (OCR unavailable on this device)'
                            : (viewsFound ? 'Views count found' : 'Views count NOT found in the screenshot'),
                      ),
                      _CheckLine(ok: _imageHash != null, label: 'Screenshot fingerprint computed (duplicate check)'),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text('1. How many views did your status get?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          TextFormField(
            controller: _viewsController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Number of views (from your screenshot)',
              hintText: 'e.g. 420',
              prefixIcon: Icon(Icons.visibility_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (views != null && views > 0) ...<Widget>[
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFFF1F8E9),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Expected earnings: ${SapMoney.leones(expected)}  (${SapMoney.ratePerView(current.ratePerView)})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text('2. Attach your proof screenshot', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          Text(
            'Open your WhatsApp Status viewers list, screenshot the eye-count, then attach it here.',
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
          const SizedBox(height: 12),
          if (_proofImage != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _proofImage!.path.isEmpty
                          ? const SizedBox(width: 54, height: 54, child: Icon(Icons.image))
                          : (kIsWeb
                              ? Image.network(_proofImage!.path, width: 54, height: 54, fit: BoxFit.cover)
                              : Image.file(File(_proofImage!.path), width: 54, height: 54, fit: BoxFit.cover)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _proofImage!.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setState(() => _proofImage = null),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD5E2D9)),
              ),
              child: const Column(
                children: <Widget>[
                  Icon(Icons.photo_outlined, size: 36, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('No screenshot yet', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('Attach the status-views screenshot', style: TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Camera'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          CheckboxListTile(
            value: _confirmPosted,
            onChanged: (bool? value) => setState(() => _confirmPosted = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text('My status stayed up for the full duration and this screenshot is genuine.'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isSubmitting ? null : () => _submit(current),
            child: _isSubmitting
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
                : const Text('Submit proof & verify'),
          ),
          const SizedBox(height: 10),
          Text(
            'Minimum ${10} verified views to earn. False proofs can suspend your publisher account.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine({required this.ok, required this.label});

  final bool? ok;
  final String label;

  @override
  Widget build(BuildContext context) {
    final IconData icon = ok == null
        ? Icons.help_outline
        : (ok! ? Icons.check_circle_outline : Icons.cancel_outlined);
    final Color color = ok == null
        ? Colors.blueGrey
        : (ok! ? const Color(0xFF0B7A3E) : const Color(0xFFC62828));
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: color, height: 1.35))),
        ],
      ),
    );
  }
}
