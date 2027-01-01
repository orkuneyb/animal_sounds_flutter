import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/coloring_data.dart';
import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/nature/note.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/question.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/widgets/drawing_painter.dart';
import 'package:animal_sounds_flutter/widgets/leave_painting_dialog.dart';
import 'package:animal_sounds_flutter/widgets/paint_tools.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

/// A finger-painting page where children can freely draw with the animal image
/// shown as a semi-transparent background reference.
class ColoringPage extends StatefulWidget {
  final Animal animal;

  const ColoringPage({super.key, required this.animal});

  @override
  State<ColoringPage> createState() => _ColoringPageState();
}

class _ColoringPageState extends State<ColoringPage> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<DrawingStroke> _strokes = [];
  List<Offset> _currentPoints = [];

  // Drawing state
  Color _selectedColor = Colors.red;
  double _selectedWidth = 8.0;
  bool _isEraser = false;

  // Counts the changes to the drawing; the saved picture shows [_savedVersion].
  int _version = 0;
  int _savedVersion = 0;

  /// Whether leaving would lose paint. Eraser strokes alone leave a white page.
  bool get _hasUnsavedPaint =>
      _version != _savedVersion && _strokes.any((stroke) => !stroke.isEraser);

  // Available palette colors
  static const List<Color> _paletteColors = [
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Color(0xFF4CAF50), // green
    Colors.blue,
    Color(0xFF9C27B0), // purple
    Colors.pink,
    Color(0xFF795548), // brown
    Colors.black,
    Colors.white,
    Colors.cyan,
    Color(0xFFE91E63), // magenta
  ];

  // Brush sizes
  static const List<double> _brushSizes = [3.0, 8.0, 15.0];

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_hasUnsavedPaint,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeave();
        },
        child: Scaffold(
          body: KraftPaper(
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, room) =>
                          // On a low screen the canvas keeps its height when
                          // the tools stand beside it.
                          room.maxHeight < 420 && room.maxWidth > room.maxHeight
                              ? _buildBeside(room.maxWidth)
                              : _buildUpright(),
                    ),
                  ),
                  PaintTray(
                    colors: _paletteColors,
                    // The eraser has no colour.
                    selected: _isEraser ? null : _selectedColor,
                    onSelected: (color) => setState(() {
                      _selectedColor = color;
                      _isEraser = false;
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  /// For the messages about saving.
  static const _noteTime = Duration(seconds: 4);

  static const _edge = EdgeInsets.fromLTRB(8, 4, 8, 6);

  Widget _buildUpright() {
    final [back, ...tools] = _tools();
    return Column(
      children: [
        Padding(
          padding: _edge,
          child: Row(
            spacing: Touch.gap,
            children: [
              back,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, room) => SizedBox(
                    // Large letters shrink before they take room from the
                    // canvas.
                    height: PaintTool.size,
                    // The animal itself says who it is where there is none.
                    child: room.maxWidth < 80
                        ? null
                        : ExcludeSemantics(
                            child: Center(
                                child: PlankSign(widget.animal.name.tr(),
                                    size: 21)),
                          ),
                  ),
                ),
              ),
              ...tools,
            ],
          ),
        ),
        Expanded(child: _buildCanvas()),
        Padding(
          padding: _edge,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: Touch.gap,
            children: _brushes(),
          ),
        ),
      ],
    );
  }

  /// The tools two by two at both sides; one below the other where that would
  /// leave a narrow canvas.
  Widget _buildBeside(double width) {
    final columns = width < 560 ? 1 : 2;
    return Row(
      children: [
        _buildSide(_tools(), columns),
        Expanded(child: _buildCanvas()),
        _buildSide(_brushes(), columns),
      ],
    );
  }

  /// Half of a split screen may be too low for them: then they scroll.
  Widget _buildSide(List<Widget> four, int columns) => Center(
        child: SingleChildScrollView(
          padding: _edge,
          child: Column(
            spacing: Touch.gap,
            children: [
              for (var i = 0; i < four.length; i += columns)
                Row(
                    spacing: Touch.gap,
                    children: four.sublist(i, i + columns)),
            ],
          ),
        ),
      );

  List<Widget> _tools() => [
        PaintTool(
          icon: Icons.arrow_back_rounded,
          label: 'back'.tr(),
          onTap: () => Navigator.maybePop(context),
        ),
        PaintTool(
          icon: Icons.undo_rounded,
          label: 'undo'.tr(),
          onTap: _strokes.isEmpty ? null : _undo,
        ),
        PaintTool(
          icon: Icons.delete_outline_rounded,
          label: 'clear_all'.tr(),
          onTap: _strokes.isEmpty ? null : _confirmClearAll,
        ),
        PaintTool(
          icon: Icons.save_alt_rounded,
          label: 'save_painting'.tr(),
          onTap: _strokes.isEmpty ? null : _savePainting,
        ),
      ];

  /// Three brushes and the eraser.
  List<Widget> _brushes() => [
        for (final (i, width) in _brushSizes.indexed)
          BrushDot(
            width: width,
            label: '${'brush'.tr()} ${i + 1}',
            color: _isEraser ? FillBar.groove : _selectedColor,
            selected: _selectedWidth == width,
            onTap: () => setState(() => _selectedWidth = width),
          ),
        PaintTool(
          icon: _isEraser ? Icons.brush_rounded : Icons.auto_fix_high_rounded,
          label: _isEraser ? 'brush'.tr() : 'eraser'.tr(),
          onTap: _toggleEraser,
          active: _isEraser,
        ),
      ];

  Widget _buildCanvas() => Semantics(
        header: true,
        label: '${'coloring_title'.tr()} - ${widget.animal.name.tr()}',
        child: _buildSheet(),
      );

  Widget _buildSheet() => RepaintBoundary(
        key: _canvasKey,
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(color: Tones.shadow, offset: Offset(0, 3)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Ghost background: the animal image at 30% opacity
                Opacity(
                  opacity: 0.3,
                  child: Image.asset(
                    widget.animal.imagePath,
                    fit: BoxFit.contain,
                  ),
                ),
                // Drawing layer
                GestureDetector(
                  onPanStart: _onPanStart,
                  onPanUpdate: _onPanUpdate,
                  onPanEnd: _onPanEnd,
                  child: CustomPaint(
                    painter: DrawingPainter(
                      strokes: _strokes,
                      currentPoints: _currentPoints,
                      currentColor: _isEraser ? Colors.white : _selectedColor,
                      currentWidth: _isEraser ? 24.0 : _selectedWidth,
                      isEraser: _isEraser,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Drawing gesture handlers
  // ---------------------------------------------------------------------------

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _currentPoints = [details.localPosition];
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _currentPoints = List.from(_currentPoints)..add(details.localPosition);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentPoints.isEmpty) return;
    setState(() {
      _strokes.add(DrawingStroke(
        points: List.from(_currentPoints),
        color: _isEraser ? Colors.white : _selectedColor,
        strokeWidth: _isEraser ? 24.0 : _selectedWidth,
        isEraser: _isEraser,
      ));
      _currentPoints = [];
      _version++;
    });
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  void _undo() {
    if (_strokes.isNotEmpty) {
      setState(() {
        _strokes.removeLast();
        _version++;
      });
    }
  }

  void _toggleEraser() {
    setState(() {
      _isEraser = !_isEraser;
    });
  }

  Future<void> _confirmClearAll() async {
    final sure = await askOnPaper(
      context,
      title: 'clear_canvas_title'.tr(),
      text: 'clear_canvas_message'.tr(),
      no: 'cancel'.tr(),
      yes: 'clear'.tr(),
      danger: true,
    );
    if (!sure || !mounted) return;
    setState(() {
      _strokes.clear();
      _version++;
    });
  }

  Future<void> _confirmLeave() async {
    final leave = await LeavePaintingDialog.show(context);
    if (leave && mounted) Navigator.pop(context);
  }

  Future<void> _savePainting() async {
    // Strokes painted while the file is written are not in the picture.
    final version = _version;
    try {
      final boundary = _canvasKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();

      if (!mounted) return;

      final provider = Provider.of<ColoringProvider>(context, listen: false);
      final path = await provider.savePainting(pngBytes, widget.animal.name);

      if (!mounted) return;

      if (path != null) {
        setState(() => _savedVersion = version);
        showNote(context, 'painting_saved'.tr(),
            icon: Icons.check_circle_rounded, duration: _noteTime);
      } else {
        _sayNotSaved();
      }
    } catch (e) {
      if (mounted) _sayNotSaved();
    }
  }

  void _sayNotSaved() => showNote(context, 'painting_save_error'.tr(),
      icon: Icons.error_rounded, duration: _noteTime);
}
