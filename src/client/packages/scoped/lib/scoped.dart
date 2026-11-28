import 'package:flutter/widgets.dart';

/// Mette un valore a disposizione di tutto il sottoalbero, cercato per tipo: chi compone l'app
/// fornisce i servizi (`Scoped<Library>(value: library, child: ...)`), chi li usa li chiede
/// (`Scoped.of<Library>(context)`) senza conoscere né chi li ha creati né gli altri servizi.
///
/// Non fa ridisegnare chi lo legge: i valori che cambiano sono `Listenable` e chi li mostra
/// li ascolta da sé.
class Scoped<T extends Object> extends InheritedWidget {
  const Scoped({super.key, required this.value, required super.child});

  final T value;

  /// Il [T] più vicino sopra [context]. Se nessuno lo fornisce l'app è composta male:
  /// è un errore, non un valore di ripiego.
  static T of<T extends Object>(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<Scoped<T>>();
    if (scope == null) {
      throw FlutterError('Nessuno Scoped<$T> sopra questo widget: va fornito da chi compone l\'app.');
    }
    return scope.value;
  }

  @override
  bool updateShouldNotify(Scoped<T> oldWidget) => !identical(value, oldWidget.value);
}
