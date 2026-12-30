// lib/rm_calculator_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Para input formatters
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class RMCalculatorDialog extends StatefulWidget {
  const RMCalculatorDialog({Key? key}) : super(key: key);

  @override
  _RMCalculatorDialogState createState() => _RMCalculatorDialogState();
}

class _RMCalculatorDialogState extends State<RMCalculatorDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _repsController = TextEditingController();

  final String _selectedUnit = 'kg'; // Sin selector de unidad en la UI actual
  double? _calculated1RM;
  List<Map<String, String>> _rmTableData = [];

  // Fórmula de Epley (según lo proporcionado)
  // 1RM = peso / [1.0278 – (0.0278 * reps)]
  static const double _epleyConst1 = 1.0278;
  static const double _epleyConst2 = 0.0278;

  @override
  void initState() {
    super.initState();
    _weightController.addListener(_calculateRM);
    _repsController.addListener(_calculateRM);
  }

  @override
  void dispose() {
    _weightController.removeListener(_calculateRM);
    _repsController.removeListener(_calculateRM);
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  void _calculateRM() {
    if (mounted && _formKey.currentState != null && !_formKey.currentState!.validate()) {
      setState(() {
        _calculated1RM = null;
        _rmTableData = [];
      });
      return;
    }

    final double? weight = double.tryParse(_weightController.text.trim().replaceAll(',', '.'));
    final int? reps = int.tryParse(_repsController.text.trim());

    if (weight == null || weight <= 0 || reps == null || reps <= 0) {
      if (mounted) { // Añadido mounted check
        setState(() {
          _calculated1RM = null;
          _rmTableData = [];
        });
      }
      return;
    }
    double oneRM;
    if (reps == 1) {
      oneRM = weight;
    } else {
      double denominator = _epleyConst1 - (_epleyConst2 * reps);
      if (denominator <= 0) {
        if (mounted) { // Añadido mounted check
          setState(() {
            _calculated1RM = null;
            _rmTableData = [];
          });
        }
        return;
      }
      oneRM = weight / denominator;
    }

    List<Map<String, String>> tableData = [];
    // RMs a mostrar en la cuadrícula (3 filas de 4 columnas)
    List<int> rMsToDisplayInGrid  = [
      1, 2, 3, 4,
      5, 6, 7, 8,
      9, 10, 11, 12,
    ];

    for (int x_val in rMsToDisplayInGrid) {
      double xRMValue;
      if (x_val == 1) {
        xRMValue = oneRM;
      } else {
        double factor = _epleyConst1 - (_epleyConst2 * x_val);
        if (factor <= 0) factor = 0.01;
        xRMValue = oneRM * factor;
      }
      tableData.add({
        'rm': '${x_val}RM',
        'value': xRMValue.toStringAsFixed(0),
      });
    }

    if (mounted) { // Añadido mounted check
      setState(() {
        _calculated1RM = oneRM;
        _rmTableData = tableData;
      });
    }
  }

  /// Builds a single 4-column row of RM estimates.
  Widget _buildRMRow(List<Map<String, String>> rowData, Color primaryColor) {
    return Row(
      children: rowData.map((data) {
        return Expanded(
          child: _buildRMCell(data['rm']!, data['value']!, primaryColor),
        );
      }).toList(),
    );
  }

  Widget _buildRMCell(String rmLabel, String value, Color primaryColor) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          rmLabel,
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _calculated1RM != null ? value : '-',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22, // Tamaño grande para el valor
            color: theme.colorScheme.onSurface,
          ),
        ),
        Text(
          _selectedUnit,
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color amarilloPrincipal = theme.brightness == Brightness.dark
        ? theme.primaryColor
        : theme.colorScheme.primary;
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.calculator_RM,
          textAlign: TextAlign.center),
      contentPadding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 0.0),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0, top: 0), // Ajusta el padding si es necesario
                child: Text(l10n.calculator_warning,
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurfaceVariant, // Un color sutil para la advertencia
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weightController,
                      decoration: InputDecoration(
                        labelText: l10n.weight,
                        hintText: 'Ej: 100',
                        suffixText: _selectedUnit,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d*([.,])?\d{0,2}')),
                      ],
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.calculator_required;
                        }
                        final double? weight = double.tryParse(value.trim().replaceAll(',', '.'));
                        if (weight == null || weight <= 0) {
                          return l10n.calculator_invalid;
                        }
                        // --- INICIO DEL CAMBIO ---
                        if (weight > 999) {
                          return 'Máx 999'; // Mensaje de error para el límite
                        }
                        // --- FIN DEL CAMBIO ---
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),

                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _repsController,
                decoration: InputDecoration(
                  labelText: l10n.repetitions,
                  hintText: 'Ej: 5',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.calculator_required;
                  }
                  final int? reps = int.tryParse(value.trim());
                  if (reps == null || reps <= 0) {
                    return l10n.calculator_invalid;
                  }
                  if (reps > 24) { // Límite práctico para la fórmula
                    return 'Máx 24';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              if (_calculated1RM != null && _rmTableData.length == 12)
                Column(
                  children: [
                    _buildRMRow(_rmTableData.sublist(0, 4), amarilloPrincipal),
                    const SizedBox(height: 16),
                    _buildRMRow(_rmTableData.sublist(4, 8), amarilloPrincipal),
                    const SizedBox(height: 16),
                    _buildRMRow(_rmTableData.sublist(8, 12), amarilloPrincipal),
                  ],
                )
              else if (_weightController.text.isNotEmpty && _repsController.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  child: Text(
                    _formKey.currentState?.validate() == false ?
                    l10n.calculator_error :
                    l10n.calculator_valid,
                    style: TextStyle(fontStyle: FontStyle.italic, color: _formKey.currentState?.validate() == false ? theme.colorScheme.error : Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: Text(l10n.close),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}