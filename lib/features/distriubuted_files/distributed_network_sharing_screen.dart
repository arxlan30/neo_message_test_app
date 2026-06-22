import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/features/distriubuted_files/widgets/distributed_contact_selection_list.dart';
import 'package:neo_messaging_app/features/distriubuted_files/widgets/distributed_file_picker.dart';
import 'package:neo_messaging_app/models/user_model.dart';
import 'package:neo_messaging_app/services/provider_service.dart';


class DistributedNetworkSharingScreen extends ConsumerStatefulWidget {
  const DistributedNetworkSharingScreen({super.key});

  @override
  ConsumerState<DistributedNetworkSharingScreen> createState() =>
      _DistributedNetworkSharingScreenState();
}

enum _DistributionTarget {
  wholeNetwork,
  specificContacts,
}

class _DistributedNetworkSharingScreenState
    extends ConsumerState<DistributedNetworkSharingScreen> {
  File? _pickedFile;
  _DistributionTarget _target = _DistributionTarget.wholeNetwork;

  final Set<String> _selectedContactIds = <String>{};

  bool _isSending = false;

  late Future<List<User>> _contactsFuture;

  @override
  void initState() {
    super.initState();
    final vm = ref.read(ProviderService.contactsProvider);
    _contactsFuture = vm.loadContacts(showError: false).then((_) => vm.contacts);
  }

  bool get _isWholeNetwork => _target == _DistributionTarget.wholeNetwork;

  bool get _canSend {
    if (_pickedFile == null) return false;
    if (_isWholeNetwork) return true;
    return _selectedContactIds.isNotEmpty;
  }

  Future<void> _handleSendPressed() async {
    if (!_canSend || _isSending) return;

    setState(() {
      _isSending = true;
    });

    try {
      await _showDistributionLoaderDialog(
        fileName: _pickedFile?.path.split(Platform.pathSeparator).last ?? '',
      );

      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Success'),
          content: const Text('Files send successfully'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (!mounted) return;
      // Return to the previous screen (e.g., Chats) after successful share.
      Navigator.of(context).pop();
      setState(() {
        _isSending = false;
        _pickedFile = null;
        _target = _DistributionTarget.wholeNetwork;
        _selectedContactIds.clear();
      });
    }
  }

  Future<void> _showDistributionLoaderDialog({required String fileName}) async {
    const int splittingSeconds = 2;
    const int distributingSeconds = 3;
    const int totalSeconds = splittingSeconds + distributingSeconds;

    final ValueNotifier<String> phaseNotifier =
        ValueNotifier<String>('Splitting file...');
    final ValueNotifier<double> progressNotifier = ValueNotifier<double>(0);

    if (false) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            elevation: 0,
            backgroundColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ValueListenableBuilder<String>(
                valueListenable: phaseNotifier,
                builder: (context, phase, _) {
                  return Container(
                    width: 420,
                    constraints: const BoxConstraints(maxWidth: 520),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.blueShade4.withOpacity(0.35),
                          AppColors.blueShade2.withOpacity(0.2),
                          Colors.white.withOpacity(0.06),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.waves,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Distributed Processing',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white.withOpacity(0.95),
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            phase,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              fontSize: 20,
                            ),
                          ),
                          if (fileName.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          ValueListenableBuilder<double>(
                            valueListenable: progressNotifier,
                            builder: (context, value, _) {
                              return Column(
                                children: [
                                  SizedBox(
                                    height: 10,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: value,
                                        backgroundColor:
                                            Colors.white.withOpacity(0.12),
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          AppColors.blueShade1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '0%',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.75),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${(value * 100).clamp(0, 100).toInt()}%',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.75),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 44,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                                AnimatedOpacity(
                                  opacity: 1,
                                  duration: const Duration(milliseconds: 200),
                                  child: const SizedBox(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Please wait...',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      );
    }

    final start = DateTime.now();
    const totalMs = 5000;

    final dialogFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ValueListenableBuilder<String>(
              valueListenable: phaseNotifier,
              builder: (context, phase, _) {
                return Container(
                  width: 420,
                  constraints: const BoxConstraints(maxWidth: 520),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.blueShade4.withOpacity(0.35),
                        AppColors.blueShade2.withOpacity(0.2),
                        Colors.white.withOpacity(0.06),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.waves,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Distributed Processing',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white.withOpacity(0.95),
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          phase,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontSize: 20,
                          ),
                        ),
                        if (fileName.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        ValueListenableBuilder<double>(
                          valueListenable: progressNotifier,
                          builder: (context, value, _) {
                            return Column(
                              children: [
                                SizedBox(
                                  height: 10,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: value,
                                      backgroundColor:
                                          Colors.white.withOpacity(0.12),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.blueShade1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '0%',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.75),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${(value * 100).clamp(0, 100).toInt()}%',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.75),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        const SizedBox(
                          height: 44,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                              SizedBox(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Please wait...',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    final timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      final elapsedMs = DateTime.now().difference(start).inMilliseconds;
      final normalized = (elapsedMs / totalMs).clamp(0.0, 1.0);
      progressNotifier.value = normalized;

      final shouldDistribute = elapsedMs >= splittingSeconds * 1000;
      phaseNotifier.value =
          shouldDistribute ? 'Distributing file...' : 'Splitting file...';

      if (elapsedMs >= totalMs) {
        t.cancel();
      }
    });

    await Future<void>.delayed(Duration(milliseconds: totalMs));
    timer.cancel();

    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    await dialogFuture;
    phaseNotifier.dispose();
    progressNotifier.dispose();
  }

  Widget _buildPickedFileCard() {
    final fileName = _pickedFile == null
        ? ''
        : _pickedFile!.path.split(Platform.pathSeparator).last;
    final fileSizeBytes = _pickedFile?.lengthSync() ?? 0;
    final fileSizeText = fileSizeBytes == 0 ? '-' : '${fileSizeBytes} bytes';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selected file',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            fileName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            fileSizeText,
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFilePicked = _pickedFile != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Distributed Network Sharing',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: AppColors.blueShade2,
      ),
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Press the below button to share the files across distributed network.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  DistributedFilePicker(
                    isDisabled: _isSending,
                    onFilePicked: (file) {
                      setState(() {
                        _pickedFile = file;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (isFilePicked) ...[
                    _buildPickedFileCard(),
                    const SizedBox(height: 16),
                    _buildTargetSelection(),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: (MediaQuery.of(context).size.height * 0.35)
                          .clamp(220.0, 360.0),
                      child: DistributedContactSelectionList(
                        contactsFuture: _contactsFuture,
                        selectedContactIds: _selectedContactIds,
                        isSelectionLocked: _isWholeNetwork || _isSending,
                        onToggleContact: (contactId) {
                          setState(() {
                            if (_selectedContactIds.contains(contactId)) {
                              _selectedContactIds.remove(contactId);
                            } else {
                              _selectedContactIds.add(contactId);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        'Choose a file to start.',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  _buildSendButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Send to',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            children: [
              RadioListTile<_DistributionTarget>(
                value: _DistributionTarget.wholeNetwork,
                groupValue: _target,
                contentPadding: const EdgeInsets.symmetric(horizontal: 0),
                title: const Text('Whole Network'),
                activeColor: AppColors.blueShade3,
                onChanged: _isSending
                    ? null
                    : (v) {
                        if (v == null) return;
                        setState(() => _target = v);
                      },
              ),
              RadioListTile<_DistributionTarget>(
                value: _DistributionTarget.specificContacts,
                groupValue: _target,
                contentPadding: const EdgeInsets.symmetric(horizontal: 0),
                title: const Text('Selected Contacts'),
                activeColor: AppColors.blueShade3,
                onChanged: _isSending
                    ? null
                    : (v) {
                        if (v == null) return;
                        setState(() => _target = v);
                      },
              ),
              const SizedBox(height: 6),
              if (_isWholeNetwork)
                const Text(
                  'Contacts selection is locked in Whole Network mode.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                )
              else
                Text(
                  'Selected contacts: ${_selectedContactIds.length}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSendButton() {
    final buttonText = _isWholeNetwork ? 'Send to Network' : 'Send to Contacts';

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _canSend && !_isSending ? _handleSendPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blueShade4,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          buttonText,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
