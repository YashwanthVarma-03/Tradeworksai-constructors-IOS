import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/contractor_service.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class PhotosGalleryScreen extends StatefulWidget {
  const PhotosGalleryScreen({super.key});

  @override
  State<PhotosGalleryScreen> createState() => _PhotosGalleryScreenState();
}

class _PhotosGalleryScreenState extends State<PhotosGalleryScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _photos = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchPhotosBundle();
      if (!mounted) return;
      setState(() {
        _photos = List<Map<String, dynamic>>.from(res['photos'] ?? const []);
      });
    } catch (e) {
      debugPrint('Error loading gallery photos: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addPhoto() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;
    final extension = (file.extension ?? '').toLowerCase();
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    try {
      await ContractorService.instance.addGalleryPhoto(
        fileBase64: base64Encode(bytes),
        fileName: file.name,
        mimeType: mimeType,
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo added'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _editCaption(Map<String, dynamic> photo) async {
    final controller =
        TextEditingController(text: (photo['caption'] ?? '').toString());
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit caption'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Caption',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final id = (photo['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await ContractorService.instance.updateGalleryPhotoCaption(
        photoId: id,
        caption: controller.text.trim(),
      );
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _removePhoto(Map<String, dynamic> photo) async {
    final id = (photo['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await ContractorService.instance.removeGalleryPhoto(id);
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          _StackHeader(
            title: 'Project photos',
            trailing: GestureDetector(
              onTap: _addPhoto,
              child: Text(
                '+ Add',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _teal,
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _isLoading && _photos.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _photos.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.9,
                      ),
                      itemBuilder: (context, index) {
                        final photo = _photos[index];
                        final url = (photo['url'] ?? '').toString();
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFEEF2F7)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(14),
                                  ),
                                  child: url.isEmpty
                                      ? const ColoredBox(
                                          color: Color(0xFFEAF1F8),
                                          child: Center(
                                            child: Icon(Icons.image_outlined),
                                          ),
                                        )
                                      : Image.network(
                                          url,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (photo['caption'] ?? 'No caption').toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: _navy,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        TextButton(
                                          onPressed: () => _editCaption(photo),
                                          child: const Text('Edit'),
                                        ),
                                        TextButton(
                                          onPressed: () => _removePhoto(photo),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StackHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _StackHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: _pageAlt,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.chevron_left, color: _navy, size: 22),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _navy,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
            const Divider(height: 1, color: _rule),
          ],
        ),
      ),
    );
  }
}
