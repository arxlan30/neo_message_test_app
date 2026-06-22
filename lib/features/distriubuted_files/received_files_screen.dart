import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/features/contacts/widgets/contact_profile_picture.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/message/pdf_reader.dart';
import 'package:neo_messaging_app/models/user_model.dart';
import 'package:neo_messaging_app/services/provider_service.dart';

class DistributedFilesScreen extends ConsumerStatefulWidget {
  const DistributedFilesScreen({super.key});

  @override
  ConsumerState<DistributedFilesScreen> createState() =>
      _DistributedFilesScreenState();
}

class _DistributedFilesScreenState extends ConsumerState<DistributedFilesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = ref.read(ProviderService.contactsProvider);
      if (!vm.loadedOnce) vm.loadContacts(showError: false);
    });
  }

  static const String _pdfUrl =
      'https://firebasestorage.googleapis.com/v0/b/neoone-d3486.firebasestorage.app/o/100G%20Networking%20Technology%20Overview%20-%20Slides%20-%20Toronto%20(August%202016).pdf?alt=media&token=1f2e993b-10e0-44f6-aa62-61db34a32eb9';

  static const String _imageUrl =
      'https://firebasestorage.googleapis.com/v0/b/neoone-d3486.firebasestorage.app/o/scaled_1000000031.jpg?alt=media&token=3e65aeb8-25df-46ba-8c74-e61794e8c1d7';

  @override
  Widget build(BuildContext context) {
    final contactsViewModel = ref.watch(ProviderService.contactsProvider);
    const barUserId = 'H78KuXtUXDnUXCPzFBzr';
    const barUserName = 'Bar Elbaum';
    final barUser = User(
      userId: barUserId,
      name: barUserName,
      image: '', // keep empty so we don't require windows media url
      neoId: '',
      pin: '',
      recoveryPass: '',
      role: 'user',
      networkName: '',
      registeredBy: 'self',
      about: '',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Distributed Network Files',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: AppColors.blueShade2,
      ),
      body: contactsViewModel.loading && !contactsViewModel.loadedOnce
          ? const Center(child: CircularProgressIndicator())
          : Builder(builder: (context) {
          final contacts = contactsViewModel.contacts;

          // Choose second user from contacts (first non-Bar user).
          final rawSecondUser = contacts.firstWhere(
            (u) => (u.userId ?? '') != barUserId,
            orElse: () => contacts.isNotEmpty ? contacts.first : barUser,
          );
          final secondUser = User(
            userId: rawSecondUser.userId ?? 'unknown',
            name: rawSecondUser.name ?? 'Unknown',
            image: rawSecondUser.image ?? '',
            neoId: rawSecondUser.neoId ?? '',
            pin: rawSecondUser.pin ?? '',
            recoveryPass: rawSecondUser.recoveryPass ?? '',
            role: rawSecondUser.role ?? 'user',
            networkName: rawSecondUser.networkName ?? '',
            registeredBy: rawSecondUser.registeredBy ?? 'self',
            about: rawSecondUser.about ?? '',
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _UserFilesSection(
                  user: barUser,
                  subtitle: 'Sent files over distributed network.',
                  tiles: [
                    _FileEntryTile(
                      title: '100G Networking Technology Overview.pdf',
                      subtitle: 'PDF • from ${barUser.name}',
                      icon: Icons.picture_as_pdf,
                      iconColor: Colors.redAccent,
                      onTap: () async {
                        await _openWithPreparation(
                          context,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PdfReader(path: _pdfUrl),
                            ),
                          ),
                        );
                      },
                    ),
                    _FileEntryTile(
                      title: 'Network diagram.jpg',
                      subtitle: 'Image • from ${barUser.name}',
                      icon: Icons.image,
                      iconColor: AppColors.blueShade3,
                      onTap: () async {
                        await _openWithPreparation(
                          context,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _DistributedImageViewer(
                                imageUrl: _imageUrl,
                                title: 'Network diagram',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _UserFilesSection(
                  user: secondUser,
                  subtitle: 'Distributed snapshots and documents.',
                  tiles: [
                    _FileEntryTile(
                      title: 'Distributed Routing Overview.pdf',
                      subtitle: 'PDF • from ${secondUser.name}',
                      icon: Icons.picture_as_pdf,
                      iconColor: Colors.redAccent,
                      onTap: () async {
                        await _openWithPreparation(
                          context,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PdfReader(path: _pdfUrl),
                            ),
                          ),
                        );
                      },
                    ),
                    _FileEntryTile(
                      title: 'NEO Networking Guide.pdf',
                      subtitle: 'PDF • from ${secondUser.name}',
                      icon: Icons.picture_as_pdf,
                      iconColor: AppColors.blueShade4,
                      onTap: () async {
                        await _openWithPreparation(
                          context,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PdfReader(path: _pdfUrl),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
    );
  }

  Future<void> _openWithPreparation(
    BuildContext context,
    Future<void> Function() openCallback,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DistributedPreparationDialog(),
    );
    await openCallback();
  }
}

class _UserFilesSection extends StatelessWidget {
  final User user;
  final String subtitle;
  final List<Widget> tiles;

  const _UserFilesSection({
    required this.user,
    required this.subtitle,
    required this.tiles,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ContactProfilePicture(contact: user),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name ?? 'Unknown',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 10),
          ...tiles,
        ],
      ),
    );
  }
}

class _FileEntryTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _FileEntryTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1.5,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: iconColor.withOpacity(0.12),
          child: Icon(
            icon,
            color: iconColor,
          ),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _DistributedPreparationDialog extends StatefulWidget {
  const _DistributedPreparationDialog();

  @override
  State<_DistributedPreparationDialog> createState() =>
      _DistributedPreparationDialogState();
}

class _DistributedPreparationDialogState
    extends State<_DistributedPreparationDialog> {
  String _phase = 'Getting file from distributed network...';
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      final elapsed = t.tick * 500;
      if (elapsed >= 1500 && elapsed < 3000) {
        setState(() {
          _phase = 'Decrypting file...';
        });
      } else if (elapsed >= 3000) {
        t.cancel();
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pop();
        }
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.blueShade4.withOpacity(0.4),
                AppColors.blueShade2.withOpacity(0.25),
                Colors.black.withOpacity(0.7),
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
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_download,
                  color: Colors.white,
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  _phase,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 18),
                const CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DistributedImageViewer extends StatelessWidget {
  final String imageUrl;
  final String title;

  const _DistributedImageViewer({
    required this.imageUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppColors.blueShade2,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

