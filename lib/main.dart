import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const UltraEditsApp());

class UltraEditsApp extends StatelessWidget {
  const UltraEditsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ultra Edits',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B0B),
        primaryColor: const Color(0xFFFF7A18),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF7A18),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          ),
        ),
      ),
      home: const EditorScreen(),
    );
  }
}

class Item {
  final String id;
  String track;
  String name;
  String path;
  String type;
  String transition;
  double x;
  double y;

  Item({
    required this.id,
    required this.track,
    required this.name,
    this.path = '',
    this.type = 'video',
    this.transition = 'None',
    this.x = 0.5,
    this.y = 0.3,
  });

  Item copy() => Item(
        id: id,
        track: track,
        name: name,
        path: path,
        type: type,
        transition: transition,
        x: x,
        y: y,
      );
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorState();
}

class _EditorState extends State<EditorScreen> {
  final picker = ImagePicker();

  List<Item> items = <Item>[];
  int selectedIndex = -1;
  final List<List<Item>> undoStack = <List<Item>>[];
  final List<List<Item>> redoStack = <List<Item>>[];

  VideoPlayerController? videoCtrl;
  String? videoPath;
  String effect = 'None';
  double speed = 1.0;
  bool exporting = false;

  static const List<String> transitions = <String>[
    'None', 'Fade', 'Zoom', 'Slide', 'Flash', 'Spin'
  ];
  static const List<String> effects = <String>[
    'None', 'Blur', 'VHS', 'Glitch', 'Vintage', 'Grain', 'Cinematic'
  ];
  static const List<String> musics = <String>[
    'Romantic Music', 'Vlog Beat', 'Sad Music', 'No Music'
  ];
  static const List<String> stickers = <String>[
    '🔥', '❤️', '⭐', '🎉', '😂', '🔔', '💎', '🌸'
  ];

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  List<Item> _snapshot() => items.map((e) => e.copy()).toList();

  void saveUndo() {
    undoStack.add(_snapshot());
    if (undoStack.length > 50) undoStack.removeAt(0);
    redoStack.clear();
  }

  void _syncEffectFromItems() {
    final fx = items.where((e) => e.track == 'effect').toList();
    effect = fx.isEmpty ? 'None' : fx.last.name;
  }

  void _videoListener() {
    if (mounted) setState(() {});
  }

  void _disposeVideo() {
    final ctrl = videoCtrl;
    if (ctrl != null) {
      ctrl.removeListener(_videoListener);
      ctrl.dispose();
    }
    videoCtrl = null;
    videoPath = null;
  }

  Future<void> playVideo(String path) async {
    _disposeVideo();
    videoPath = path;
    final ctrl = VideoPlayerController.file(File(path));
    try {
      await ctrl.initialize();
      if (!mounted || videoPath != path) {
        ctrl.dispose();
        return;
      }
      ctrl.addListener(_videoListener);
      setState(() => videoCtrl = ctrl);
      await ctrl.setPlaybackSpeed(speed);
      await ctrl.play();
    } catch (e) {
      ctrl.dispose();
      if (mounted) {
        videoPath = null;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ভিডিও চালানো যায়নি: $e')),
        );
      }
    }
  }

  void _syncVideo() {
    final videos = items
        .where((e) => e.track == 'video' && e.type == 'video')
        .toList();
    if (videos.isEmpty) {
      if (videoCtrl != null) {
        _disposeVideo();
        if (mounted) setState(() {});
      }
      return;
    }
    if (videoPath != videos.first.path) playVideo(videos.first.path);
  }

  void undo() {
    if (undoStack.isEmpty) return;
    redoStack.add(_snapshot());
    final restored = undoStack.removeLast();
    setState(() {
      items = restored;
      selectedIndex = -1;
      _syncEffectFromItems();
    });
    _syncVideo();
  }

  void redo() {
    if (redoStack.isEmpty) return;
    undoStack.add(_snapshot());
    final restored = redoStack.removeLast();
    setState(() {
      items = restored;
      selectedIndex = -1;
      _syncEffectFromItems();
    });
    _syncVideo();
  }

  void _addItem(Item item) {
    saveUndo();
    setState(() {
      items.add(item);
      selectedIndex = items.length - 1;
    });
  }

  void _updateSelected(void Function(Item item) update) {
    if (selectedIndex < 0 || selectedIndex >= items.length) return;
    saveUndo();
    setState(() => update(items[selectedIndex]));
  }

  void deleteSelected() {
    final idx = selectedIndex;
    if (idx < 0 || idx >= items.length) return;
    final removed = items[idx];
    saveUndo();
    setState(() {
      items.removeAt(idx);
      selectedIndex = -1;
    });
    if (removed.path.isNotEmpty && removed.path == videoPath) _disposeVideo();
    _syncVideo();
  }

  void moveLayerUp() {
    final idx = selectedIndex;
    if (idx < 0 || idx >= items.length - 1) return;
    saveUndo();
    setState(() {
      final tmp = items[idx];
      items[idx] = items[idx + 1];
      items[idx + 1] = tmp;
      selectedIndex = idx + 1;
    });
  }

  void moveLayerDown() {
    final idx = selectedIndex;
    if (idx <= 0 || idx >= items.length) return;
    saveUndo();
    setState(() {
      final tmp = items[idx];
      items[idx] = items[idx - 1];
      items[idx - 1] = tmp;
      selectedIndex = idx - 1;
    });
  }

  void showAddMediaSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('মিডিয়া যোগ করো',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.video_library, color: Colors.orange),
                title: const Text('গ্যালারি থেকে ভিডিও'),
                onTap: () {
                  Navigator.pop(context);
                  pickMedia(video: true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.image, color: Colors.orange),
                title: const Text('গ্যালারি থেকে ছবি'),
                onTap: () {
                  Navigator.pop(context);
                  pickMedia(video: false);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.orange),
                title: const Text('ক্যামেরা থেকে ছবি'),
                onTap: () {
                  Navigator.pop(context);
                  pickMedia(video: false, source: ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> pickMedia({
    required bool video,
    ImageSource source = ImageSource.gallery,
  }) async {
    XFile? file;
    try {
      file = video
          ? await picker.pickVideo(source: source)
          : await picker.pickImage(source: source);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('মিডিয়া নির্বাচন করা যায়নি: $e')),
        );
      }
      return;
    }
    if (file == null || !mounted) return;
    _addItem(Item(
      id: _newId(),
      track: 'video',
      name: file.name,
      path: file.path,
      type: video ? 'video' : 'image',
    ));
    if (video) playVideo(file.path);
  }

  Future<void> replaceSelected() async {
    final idx = selectedIndex;
    if (idx < 0 || idx >= items.length) return;
    final cur = items[idx];
    switch (cur.track) {
      case 'text':
        showTextDialog(cur);
        return;
      case 'music':
        showMusicDialog(cur);
        return;
      case 'effect':
        showEffectDialog(cur);
        return;
      case 'sticker':
        showStickerDialog(cur);
        return;
    }
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('ক্লিপ বদলাও',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.video_library, color: Colors.orange),
                title: const Text('নতুন ভিডিও দাও'),
                onTap: () {
                  Navigator.pop(context);
                  replaceVideo(idx, video: true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.image, color: Colors.orange),
                title: const Text('নতুন ছবি দাও'),
                onTap: () {
                  Navigator.pop(context);
                  replaceVideo(idx, video: false);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> replaceVideo(int idx, {required bool video}) async {
    XFile? file;
    try {
      file = video
          ? await picker.pickVideo(source: ImageSource.gallery)
          : await picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('মিডিয়া নির্বাচন করা যায়নি: $e')),
        );
      }
      return;
    }
    if (file == null || !mounted) return;
    if (idx < 0 || idx >= items.length) return;
    final old = items[idx];
    saveUndo();
    setState(() {
      items[idx] = Item(
        id: old.id,
        track: 'video',
        name: file!.name,
        path: file.path,
        type: video ? 'video' : 'image',
        transition: old.transition,
        x: old.x,
        y: old.y,
      );
      selectedIndex = idx;
    });
    if (video) {
      playVideo(file.path);
    } else if (videoPath == old.path) {
      _disposeVideo();
      setState(() {});
    }
  }

  void showTransitionSheet(int idx) {
    if (idx < 0 || idx >= items.length) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('Transition বেছে নাও',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: transitions.map((t) {
                return ElevatedButton(
                  onPressed: () {
                    saveUndo();
                    setState(() => items[idx].transition = t);
                    Navigator.pop(context);
                  },
                  child: Text(t),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void showTextDialog([Item? old]) {
    final controller = TextEditingController(text: old?.name ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Text লিখো'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'এখানে লিখো - SUNSET'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) {
                Navigator.pop(context);
                return;
              }
              saveUndo();
              setState(() {
                if (old != null) {
                  final i = items.indexOf(old);
                  if (i >= 0) items[i].name = text;
                } else {
                  _addItemWithoutUndo(Item(
                    id: _newId(),
                    track: 'text',
                    name: text,
                    x: 0.5,
                    y: 0.3,
                  ));
                }
              });
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _addItemWithoutUndo(Item item) {
    items.add(item);
    selectedIndex = items.length - 1;
  }

  void showMusicDialog([Item? old]) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: musics.map((m) {
            return ListTile(
              leading: const Icon(Icons.music_note, color: Colors.orange),
              title: Text(m),
              onTap: () {
                saveUndo();
                setState(() {
                  if (old != null) {
                    final i = items.indexOf(old);
                    if (i >= 0) items[i].name = m;
                  } else {
                    _addItemWithoutUndo(Item(
                      id: _newId(),
                      track: 'music',
                      name: m,
                    ));
                  }
                });
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void showEffectDialog([Item? old]) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('এফেক্ট বেছে নাও',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: effects.map((e) {
                return ElevatedButton(
                  onPressed: () {
                    saveUndo();
                    setState(() {
                      effect = e;
                      if (old != null) {
                        final i = items.indexOf(old);
                        if (i >= 0) items[i].name = e;
                      } else {
                        final i = items.indexWhere((it) => it.track == 'effect');
                        if (i >= 0) {
                          items[i].name = e;
                          selectedIndex = i;
                        } else {
                          _addItemWithoutUndo(Item(
                            id: _newId(),
                            track: 'effect',
                            name: e,
                          ));
                        }
                      }
                    });
                    Navigator.pop(context);
                  },
                  child: Text(e),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void showStickerDialog([Item? old]) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('স্টিকার বেছে নাও',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: stickers.map((s) {
                return GestureDetector(
                  onTap: () {
                    saveUndo();
                    setState(() {
                      if (old != null) {
                        final i = items.indexOf(old);
                        if (i >= 0) items[i].name = s;
                      } else {
                        _addItemWithoutUndo(Item(
                          id: _newId(),
                          track: 'sticker',
                          name: s,
                          x: 0.5,
                          y: 0.5,
                        ));
                      }
                    });
                    Navigator.pop(context);
                  },
                  child: Text(s, style: const TextStyle(fontSize: 36)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _editSelected(Item sel) {
    switch (sel.track) {
      case 'text':
        showTextDialog(sel);
        break;
      case 'music':
        showMusicDialog(sel);
        break;
      case 'effect':
        showEffectDialog(sel);
        break;
      case 'sticker':
        showStickerDialog(sel);
        break;
      default:
        replaceSelected();
    }
  }

  Future<void> doExport() async {
    if (exporting) return;
    setState(() => exporting = true);
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ExportDialog(),
    );
    if (!mounted) return;
    setState(() => exporting = false);
    if (done == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Export Done - 1080p Ready (demo)')),
      );
    }
  }

  List<Item> trackItems(String track) =>
      items.where((e) => e.track == track).toList();

  IconData _iconFor(Item it) {
    switch (it.track) {
      case 'text':
        return Icons.text_fields;
      case 'music':
        return Icons.music_note;
      case 'effect':
        return Icons.auto_fix_high;
      case 'sticker':
        return Icons.emoji_emotions;
      default:
        return it.type == 'image' ? Icons.image : Icons.movie;
    }
  }

  IconData _trackIcon(String track) {
    switch (track) {
      case 'text':
        return Icons.text_fields;
      case 'music':
        return Icons.music_note;
      case 'effect':
        return Icons.auto_fix_high;
      default:
        return Icons.video_library;
    }
  }

  Widget _applyEffect(Widget child) {
    switch (effect) {
      case 'Blur':
        return ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: child,
        );
      case 'VHS':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            1.1, 0.0, 0.0, 0, 0.0, //
            0.0, 0.85, 0.1, 0, 0.0, //
            0.05, 0.0, 1.2, 0, 0.0, //
            0.0, 0.0, 0.0, 1, 0.0,
          ]),
          child: child,
        );
      case 'Glitch':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            1.3, -0.2, 0.2, 0, 0.0, //
            0.2, 0.8, 0.2, 0, 0.0, //
            -0.1, 0.3, 1.3, 0, 0.0, //
            0.0, 0.0, 0.0, 1, 0.0,
          ]),
          child: child,
        );
      case 'Vintage':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.393, 0.769, 0.189, 0, 0, //
            0.349, 0.686, 0.168, 0, 0, //
            0.272, 0.534, 0.131, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: child,
        );
      case 'Grain':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            1.1, 0, 0, 0, -0.02, //
            0, 1.1, 0, 0, -0.02, //
            0, 0, 1.1, 0, -0.02, //
            0, 0, 0, 1, 0,
          ]),
          child: child,
        );
      case 'Cinematic':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            1.1, 0.05, 0, 0, 0, //
            0, 1.05, 0.05, 0, 0, //
            0, 0.05, 1.15, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: child,
        );
      default:
        return child;
    }
  }

  Widget _buildBase() {
    final videos = items.where((e) => e.track == 'video').toList();
    if (videos.isEmpty) {
      return Center(
        child: ElevatedButton.icon(
          onPressed: showAddMediaSheet,
          icon: const Icon(Icons.add),
          label: const Text('+ Add Media'),
        ),
      );
    }
    final first = videos.first;
    if (first.type == 'image') {
      return _applyEffect(Image.file(
        File(first.path),
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(Icons.broken_image, color: Colors.white54, size: 48),
        ),
      ));
    }
    final ctrl = videoCtrl;
    if (ctrl != null && videoPath == first.path && ctrl.value.isInitialized) {
      final raw = ctrl.value.aspectRatio;
      final ratio = (raw.isFinite && raw > 0) ? raw : 16 / 9;
      return Stack(
        children: <Widget>[
          Positioned.fill(
            child: _applyEffect(Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: VideoPlayer(ctrl),
              ),
            )),
          ),
          Center(
            child: IconButton(
              icon: Icon(
                ctrl.value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                size: 60,
                color: Colors.white,
              ),
              onPressed: () => setState(() {
                ctrl.value.isPlaying ? ctrl.pause() : ctrl.play();
              }),
            ),
          ),
        ],
      );
    }
    return _applyEffect(Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.play_circle_fill, size: 60, color: Colors.white),
          Text(first.name, style: const TextStyle(color: Colors.white)),
          Text('Effect: $effect | Speed: ${speed.toStringAsFixed(1)}x',
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: () => playVideo(first.path),
            icon: const Icon(Icons.play_arrow),
            label: const Text('চালান'),
          ),
        ],
      ),
    ));
  }

  Widget _buildLayer(Item layer, double w, double h) {
    final idx = items.indexOf(layer);
    final isSel = idx == selectedIndex;
    final maxLeft = w > 100 ? w - 100 : 0.0;
    final maxTop = h > 60 ? h - 60 : 0.0;
    final left = (layer.x * maxLeft).clamp(0.0, maxLeft).toDouble();
    final top = (layer.y * maxTop).clamp(0.0, maxTop).toDouble();
    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onTap: () => setState(() => selectedIndex = idx),
        onPanUpdate: (d) {
          setState(() {
            layer.x = (layer.x + d.delta.dx / (w == 0 ? 1 : w))
                .clamp(0.0, 0.9)
                .toDouble();
            layer.y = (layer.y + d.delta.dy / (h == 0 ? 1 : h))
                .clamp(0.0, 0.9)
                .toDouble();
          });
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black54,
            border: Border.all(
              color: isSel ? Colors.orange : Colors.transparent,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            layer.name,
            style: TextStyle(
              color: Colors.white,
              fontSize: layer.track == 'sticker' ? 36 : 20,
              fontWeight: FontWeight.bold,
              shadows: layer.track == 'text'
                  ? const <Shadow>[
                      Shadow(offset: Offset(1, 1), blurRadius: 4, color: Colors.black)
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final ph = (w * 9 / 16).clamp(0.0, box.maxHeight).toDouble();
        final layers = items
            .where((e) => e.track == 'text' || e.track == 'sticker')
            .toList();
        return Center(
          child: Container(
            width: w,
            height: ph,
            color: Colors.black,
            child: Stack(
              children: <Widget>[
                Positioned.fill(child: _buildBase()),
                ...layers.map((layer) => _buildLayer(layer, w, ph)).toList(),
                if (selectedIndex >= 0 && selectedIndex < items.length)
                  Positioned(
                    bottom: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      color: Colors.black54,
                      child: Text(
                        'Selected: ${items[selectedIndex].name}',
                        style: const TextStyle(
                            color: Colors.orange, fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _properties(Item? sel) {
    if (sel == null) {
      return const SizedBox(
        height: 36,
        child: Center(
          child: Text('ক্লিপ সিলেক্ট করো - টেক্সট/স্টিকার টেনে সরানো যাবে',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
        ),
      );
    }
    final isRealVideo = sel.track == 'video' && sel.type == 'video';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(_iconFor(sel), size: 18, color: Colors.orange),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  sel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              IconButton(
                tooltip: 'Replace',
                icon: const Icon(Icons.swap_horiz, size: 20),
                onPressed: replaceSelected,
              ),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit, size: 20),
                onPressed: () => _editSelected(sel),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: deleteSelected,
              ),
              IconButton(
                tooltip: 'Layer up',
                icon: const Icon(Icons.arrow_upward, size: 20),
                onPressed: moveLayerUp,
              ),
              IconButton(
                tooltip: 'Layer down',
                icon: const Icon(Icons.arrow_downward, size: 20),
                onPressed: moveLayerDown,
              ),
            ],
          ),
          if (isRealVideo)
            Row(
              children: <Widget>[
                const Text('Speed', style: TextStyle(fontSize: 11)),
                Expanded(
                  child: Slider(
                    min: 0.25,
                    max: 3.0,
                    value: speed,
                    onChanged: (v) {
                      setState(() => speed = v);
                      videoCtrl?.setPlaybackSpeed(v);
                    },
                  ),
                ),
                Text('${speed.toStringAsFixed(2)}x',
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
          if (sel.track == 'video')
            SizedBox(
              height: 30,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: transitions.map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      label: Text(t, style: const TextStyle(fontSize: 10)),
                      selected: sel.transition == t,
                      onSelected: (_) => _updateSelected((it) => it.transition = t),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _clipTile(Item it, int idx) {
    final sel = idx == selectedIndex;
    return GestureDetector(
      onTap: () => setState(() => selectedIndex = idx),
      onLongPress: () => _editSelected(it),
      child: Container(
        width: 96,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: sel ? Colors.orange : const Color(0xFF222222),
          borderRadius: BorderRadius.circular(10),
          border: sel ? Border.all(color: Colors.white) : null,
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(_iconFor(it),
                  size: 14, color: sel ? Colors.black : Colors.white70),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  it.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11, color: sel ? Colors.black : Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _transitionMarker(int idx, String t) {
    return GestureDetector(
      onTap: () => showTransitionSheet(idx),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: t == 'None' ? Colors.white24 : Colors.orange,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            t == 'None' ? '+' : '✓',
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.white, fontSize: 11),
          ),
        ),
      ),
    );
  }

  void _addForTrack(String track) {
    switch (track) {
      case 'video':
        showAddMediaSheet();
        break;
      case 'text':
        showTextDialog();
        break;
      case 'music':
        showMusicDialog();
        break;
      case 'effect':
        showEffectDialog();
        break;
    }
  }

  Widget trackRow(String label, String track) {
    final list = trackItems(track);
    return SizedBox(
      height: 58,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 36,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(_trackIcon(track), size: 16, color: Colors.orange),
                Text(label,
                    style: const TextStyle(fontSize: 10, color: Colors.orange)),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? InkWell(
                    onTap: () => _addForTrack(track),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text('+ Add',
                            style: TextStyle(color: Colors.white54)),
                      ),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: list.length * 2 - 1,
                    itemBuilder: (_, i) {
                      if (i.isOdd) {
                        final it = list[(i + 1) ~/ 2];
                        final idx = items.indexOf(it);
                        return _transitionMarker(idx, it.transition);
                      }
                      final it = list[i ~/ 2];
                      return _clipTile(it, items.indexOf(it));
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _toolButton(IconData icon, String label, VoidCallback onTap) {
    return SizedBox(
      width: 66,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 20, color: Colors.orange),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _toolbar() {
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          _toolButton(Icons.add, 'Media', showAddMediaSheet),
          _toolButton(Icons.text_fields, 'Text', () => showTextDialog()),
          _toolButton(Icons.music_note, 'Music', () => showMusicDialog()),
          _toolButton(Icons.auto_fix_high, 'FX', () => showEffectDialog()),
          _toolButton(Icons.emoji_emotions, 'Sticker', () => showStickerDialog()),
          _toolButton(Icons.undo, 'Undo', undo),
          _toolButton(Icons.redo, 'Redo', redo),
          _toolButton(Icons.delete_outline, 'Delete', deleteSelected),
          _toolButton(Icons.arrow_upward, 'Up', moveLayerUp),
          _toolButton(Icons.arrow_downward, 'Down', moveLayerDown),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sel =
        selectedIndex >= 0 && selectedIndex < items.length ? items[selectedIndex] : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ultra Edits'),
        centerTitle: true,
        actions: <Widget>[
          IconButton(
            tooltip: 'Undo',
            icon: const Icon(Icons.undo),
            onPressed: undoStack.isEmpty ? null : undo,
          ),
          IconButton(
            tooltip: 'Redo',
            icon: const Icon(Icons.redo),
            onPressed: redoStack.isEmpty ? null : redo,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(flex: 4, child: _preview()),
            const Divider(height: 1),
            _properties(sel),
            const Divider(height: 1),
            Expanded(
              flex: 3,
              child: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    trackRow('Video', 'video'),
                    trackRow('Text', 'text'),
                    trackRow('Music', 'music'),
                    trackRow('FX', 'effect'),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            _toolbar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: exporting ? null : doExport,
                  icon: const Icon(Icons.file_upload_outlined),
                  label: const Text('Export 1080p'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExportDialog extends StatefulWidget {
  const ExportDialog({super.key});

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    for (int i = 0; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
      setState(() => _progress = i / 10);
    }
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Export'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LinearProgressIndicator(value: _progress),
          const SizedBox(height: 8),
          Text('${(_progress * 100).round()}%'),
          const SizedBox(height: 8),
          const Text(
            'ডেমো এক্সপোর্ট - এখনো প্রকৃত ভিডিও ফাইল তৈরি হয় না',
            style: TextStyle(fontSize: 11, color: Colors.white54),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
