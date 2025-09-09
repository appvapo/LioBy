import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lioby/gemini/gemini_config.dart';

class AiChatSheet extends StatefulWidget {
  const AiChatSheet({super.key});

  @override
  State<AiChatSheet> createState() => _AiChatSheetState();
}

class _AiChatSheetState extends State<AiChatSheet> {
  static const Color _lavenderLight = Color(0xFFE6E6FA);

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _client = GeminiClient();
  bool _loading = false;

  final List<_PickedImage> _pendingImages = [];

  final List<_Message> _messages = [
    _Message(
        role: 'system',
        text:
            'Tu es un assistant IA utile et bienveillant pour des parents. Réponds en français, avec clarté et empathie. N\'offre pas de diagnostic médical. Pour toute urgence, conseille de contacter un professionnel de santé.'),
  ];

  @override
  void initState() {
    super.initState();
    _messages.add(const _Message(
        role: 'assistant',
        text: 'Bienvenue ! Comment puis-je vous aider aujourd\'hui ?'));
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(source: source, maxWidth: 1600, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = _guessMime(file.path, bytes);
      setState(() => _pendingImages.add(_PickedImage(bytes: bytes, mimeType: mime)));
    } catch (_) {}
  }

  String _guessMime(String path, Uint8List bytes) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;
    setState(() {
      _messages.add(_Message(role: 'user', text: text, images: List.of(_pendingImages)));
      _loading = true;
      _controller.clear();
      _pendingImages.clear();
    });
    await Future.delayed(const Duration(milliseconds: 40));
    _scrollToEnd();

    try {
      final req = _messages.map((m) {
          return GeminiMessage(
            role: m.role,
            content: m.text,
            images: (m.role == 'user' && m.images != null)
                ? m.images!.map((p) => GeminiInlineImage(mimeType: p.mimeType, base64: base64Encode(p.bytes))).toList()
                : null,
          );
        }).toList(growable: false);
      final reply = await _client.chat(messages: req);
      setState(() => _messages.add(_Message(role: 'assistant', text: reply)));
    } catch (e) {
      setState(() {
        _messages.add(_Message(
            role: 'assistant',
            text:
                'Désolé, je n\'ai pas pu répondre pour le moment. ${e.toString()}'));
      });
    } finally {
      setState(() => _loading = false);
      await Future.delayed(const Duration(milliseconds: 40));
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(_scroll.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.82;
    final visibleMessages =
        _messages.where((m) => m.role != 'system').toList(growable: false);

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, -2)),
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 40,
                offset: const Offset(0, -8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Column(children: [
            const SizedBox(height: 8),
            Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.black54.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: const Center(
                child: Text('Lio Ai', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
              ),
            ),
            const Divider(height: 1),
            if (!_client.isConfigured)
              Container(
                width: double.infinity,
                color: Colors.yellow.withValues(alpha: 0.18),
                padding: const EdgeInsets.all(12),
                child: const Text(
                    'L\'assistant IA n\'est pas encore configuré. Réessayez plus tard.'),
              ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                itemCount: visibleMessages.length + (_loading ? 1 : 0),
                itemBuilder: (ctx, i) {
                  if (_loading && i == visibleMessages.length) {
                    return const _TypingBubble();
                  }
                  final msg = visibleMessages[i];
                  final isUser = msg.role == 'user';
                  return _Bubble(isUser: isUser, text: msg.text, images: msg.images);
                },
              ),
            ),
            const Divider(height: 1),
            if (_pendingImages.isNotEmpty)
              SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                  itemCount: _pendingImages.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final p = _pendingImages[i];
                    return Stack(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(p.bytes, width: 86, height: 86, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () => setState(() => _pendingImages.removeAt(i)),
                          customBorder: const CircleBorder(),
                          child: Container(
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), shape: BoxShape.circle),
                            padding: const EdgeInsets.all(2),
                            child: const Icon(Icons.close, size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, media.viewInsets.bottom + 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                IconButton(
                  icon: const Icon(Icons.add_photo_alternate_outlined, color: Colors.deepPurple),
                  onPressed: _loading
                      ? null
                      : () async {
                          final choice = await showModalBottomSheet<String>(
                            context: context,
                            showDragHandle: true,
                            builder: (ctx) => SafeArea(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                ListTile(
                                  leading: const Icon(Icons.photo_camera_outlined),
                                  title: const Text('Appareil photo'),
                                  onTap: () => Navigator.of(ctx).pop('camera'),
                                ),
                                ListTile(
                                  leading: const Icon(Icons.photo_library_outlined),
                                  title: const Text('Galerie'),
                                  onTap: () => Navigator.of(ctx).pop('gallery'),
                                ),
                              ]),
                            ),
                          );
                          if (choice == 'camera') await _pick(ImageSource.camera);
                          if (choice == 'gallery') await _pick(ImageSource.gallery);
                        },
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.08))),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 6,
                        textInputAction: TextInputAction.newline,
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'Posez votre question...'),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 52,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _lavenderLight,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: const CircleBorder(),
                        padding: EdgeInsets.zero),
                    onPressed: (_loading || !_client.isConfigured) ? null : _send,
                    child: _loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Message {
  final String role; // 'user' | 'assistant' | 'system'
  final String text;
  final List<_PickedImage>? images; // only for user messages
  const _Message({required this.role, required this.text, this.images});
}

class _PickedImage {
  final Uint8List bytes;
  final String mimeType;
  _PickedImage({required this.bytes, required this.mimeType});
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.isUser, required this.text, this.images});
  final bool isUser;
  final String text;
  final List<_PickedImage>? images;

  @override
  Widget build(BuildContext context) {
    const lavender = Color(0xFFE6E6FA);
    final bg = isUser ? lavender : Colors.grey.shade200;
    final fg = isUser ? Colors.black87 : Colors.black87;

    Widget textWidget() => Text(text, style: TextStyle(color: fg), softWrap: true, overflow: TextOverflow.visible);

    Widget imagesWidget() {
      final imgs = images ?? const <_PickedImage>[];
      if (imgs.isEmpty) return const SizedBox.shrink();
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: imgs.map((p) => ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(p.bytes, width: 180, height: 140, fit: BoxFit.cover),
        )).toList(),
      );
    }

    final children = <Widget>[];
    if (text.isNotEmpty) children.add(textWidget());
    if ((images?.isNotEmpty ?? false)) {
      if (children.isNotEmpty) children.add(const SizedBox(height: 8));
      children.add(imagesWidget());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) const CircleAvatar(radius: 12, child: Text('🤖', style: TextStyle(fontSize: 14))),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) const CircleAvatar(radius: 12, child: Icon(Icons.person, size: 16)),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const CircleAvatar(
                radius: 12, child: Text('🤖', style: TextStyle(fontSize: 14))),
            const SizedBox(width: 8),
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _Dot(controller: _controller, offset: 0.0),
                  const SizedBox(width: 4),
                  _Dot(controller: _controller, offset: 0.2),
                  const SizedBox(width: 4),
                  _Dot(controller: _controller, offset: 0.4),
                ]),
              ),
            ),
          ]),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.controller, required this.offset});
  final Animation<double> controller;
  final double offset;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = (controller.value + offset) % 1.0;
        final scale = 0.7 + (t < 0.5 ? t : (1 - t)) * 0.6; // pulsing 0.7 -> 1.0
        final opacity = 0.5 + (t < 0.5 ? t : (1 - t)) * 0.5; // 0.5 -> 1.0
        return Opacity(
          opacity: opacity,
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Container(
          width: 8,
          height: 8,
          decoration:
              const BoxDecoration(color: Colors.grey, shape: BoxShape.circle)),
    );
  }
}
