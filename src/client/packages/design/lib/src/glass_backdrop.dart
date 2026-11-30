import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Keep the same blur under the lens and in the fallback.
const _glassBlurSigma = 8.0;

/// Refraction where available; a clipped Gaussian backdrop everywhere else.
class GlassBackdrop extends StatefulWidget {
  const GlassBackdrop({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  State<GlassBackdrop> createState() => _GlassBackdropState();
}

class _GlassBackdropState extends State<GlassBackdrop> {
  static Future<ui.FragmentProgram?>? _program;
  ui.FragmentShader? _shader;

  static Future<ui.FragmentProgram?> _loadProgram() async {
    try {
      return await ui.FragmentProgram.fromAsset(
        'packages/design/shaders/glass.frag',
      );
    } catch (error) {
      debugPrint('Glass shader unavailable; using blur: $error');
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    if (ui.ImageFilter.isShaderFilterSupported) {
      (_program ??= _loadProgram()).then((program) {
        if (!mounted || program == null) return;
        try {
          final shader = program.fragmentShader();
          setState(() => _shader = shader);
        } catch (error) {
          debugPrint('Glass shader initialization failed; using blur: $error');
        }
      });
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) {
      return BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: _glassBlurSigma,
          sigmaY: _glassBlurSigma,
        ),
        child: widget.child,
      );
    }
    return BackdropFilter(
      filter: ui.ImageFilter.blur(
        sigmaX: _glassBlurSigma,
        sigmaY: _glassBlurSigma,
      ),
      child: _RefractiveBackdrop(
        shader: shader,
        radius: widget.radius,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
        child: widget.child,
      ),
    );
  }
}

class _RefractiveBackdrop extends SingleChildRenderObjectWidget {
  const _RefractiveBackdrop({
    required this.shader,
    required this.radius,
    required this.devicePixelRatio,
    required super.child,
  });
  final ui.FragmentShader shader;
  final double radius;
  final double devicePixelRatio;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRefractiveBackdrop(shader, radius, devicePixelRatio);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRefractiveBackdrop renderObject,
  ) {
    renderObject.configure(shader, radius, devicePixelRatio);
  }
}

class _RenderRefractiveBackdrop extends RenderProxyBox {
  _RenderRefractiveBackdrop(this._shader, this._radius, this._devicePixelRatio);
  ui.FragmentShader _shader;
  double _radius;
  double _devicePixelRatio;

  void configure(
    ui.FragmentShader shader,
    double radius,
    double devicePixelRatio,
  ) {
    if (_shader == shader &&
        _radius == radius &&
        _devicePixelRatio == devicePixelRatio) {
      return;
    }
    _shader = shader;
    _radius = radius;
    _devicePixelRatio = devicePixelRatio;
    markNeedsPaint();
  }

  @override
  BackdropFilterLayer? get layer => super.layer as BackdropFilterLayer?;

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      layer = null;
      return;
    }
    final rect = MatrixUtils.transformRect(
      getTransformTo(null),
      Offset.zero & size,
    );
    final dpr = _devicePixelRatio;
    _shader
      ..setFloat(2, rect.left * dpr)
      ..setFloat(3, rect.top * dpr)
      ..setFloat(4, rect.width * dpr)
      ..setFloat(5, rect.height * dpr)
      ..setFloat(6, _radius * dpr)
      ..setFloat(7, dpr);
    layer ??= BackdropFilterLayer();
    layer!.filter = ui.ImageFilter.shader(_shader);
    layer!.blendMode = ui.BlendMode.srcOver;
    context.pushLayer(layer!, super.paint, offset);
  }
}
