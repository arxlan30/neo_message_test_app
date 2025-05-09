import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view_gallery.dart';

import '../../../../services/state_service.dart';
import '../conditional/conditional.dart';
import 'package:neo_messaging_app/models/chat_models/preview_image.dart';

class ImageGallery extends StatelessWidget {
  const ImageGallery({
    super.key,
    this.imageHeaders,
    this.imageProviderBuilder,
    required this.images,
    required this.onClosePressed,
    this.options = const ImageGalleryOptions(),
    required this.pageController,
  });

  /// See [Chat.imageHeaders].
  final Map<String, String>? imageHeaders;

  /// See [Chat.imageProviderBuilder].
  final ImageProvider Function({
    required String uri,
    required Map<String, String>? imageHeaders,
    required Conditional conditional,
  })? imageProviderBuilder;

  /// Images to show in the gallery.
  final List<PreviewImage> images;

  /// Triggered when the gallery is swiped down or closed via the icon.
  final VoidCallback onClosePressed;

  /// Customisation options for the gallery.
  final ImageGalleryOptions options;

  /// Page controller for the image pages.
  final PageController pageController;

  Widget _imageGalleryLoadingBuilder(ImageChunkEvent? event) => Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            value: event == null || event.expectedTotalBytes == null
                ? 0
                : event.cumulativeBytesLoaded / event.expectedTotalBytes!,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Dismissible(
        key: const Key('photo_view_gallery'),
        direction: DismissDirection.down,
        onDismissed: (direction) => onClosePressed(),
        child: Stack(
          children: [
            CachedNetworkImage(
              imageUrl:
                  "${StateService.windowsIpAddress!.trim()}:8080/media?url=${images.first.uri}",
              fit: BoxFit.contain,
              placeholder: (context, url) =>
                  const Center(child: CircularProgressIndicator()),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ),
            PhotoViewGallery.builder(
              builder: (BuildContext context, int index) =>
                  PhotoViewGalleryPageOptions(
                imageProvider: StateService.isLocalPath(images[index].uri)
                    ? FileImage(
                        File(images[index].uri),
                      )
                    : CachedNetworkImageProvider(
                        "${StateService.windowsIpAddress!.trim()}:8080/media?url=${images[index].uri}",
                      ),
                minScale: options.minScale,
                maxScale: options.maxScale,
              ),
              itemCount: images.length,
              loadingBuilder: (context, event) =>
                  _imageGalleryLoadingBuilder(event),
              pageController: pageController,
              scrollPhysics: const ClampingScrollPhysics(),
            ),
            Positioned.directional(
              end: 16,
              textDirection: Directionality.of(context),
              top: 56,
              child: CloseButton(
                color: Colors.white,
                onPressed: onClosePressed,
              ),
            ),
          ],
        ),
      );
}

class ImageGalleryOptions {
  const ImageGalleryOptions({
    this.maxScale,
    this.minScale,
  });

  /// See [PhotoViewGalleryPageOptions.maxScale].
  final dynamic maxScale;

  /// See [PhotoViewGalleryPageOptions.minScale].
  final dynamic minScale;
}
