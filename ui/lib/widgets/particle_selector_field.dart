import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/services/simulation_runner.dart';

import '../data/isotope_data.dart';
import '../data/periodic_table_data.dart';
import 'periodic_table_picker.dart';

class ParticleSelectorField extends StatelessWidget {
  const ParticleSelectorField({
    super.key,
    required this.selectedElement,
    required this.selectedIsotope,
    required this.onElementChanged,
    required this.onIsotopeChanged,
    required this.useEndfFile,
    required this.onUseEndfFileChanged,
  });

  final PeriodicElementData selectedElement;
  final IsotopeData selectedIsotope;
  final ValueChanged<PeriodicElementData> onElementChanged;
  final ValueChanged<IsotopeData> onIsotopeChanged;
  final bool useEndfFile;
  final ValueChanged<bool> onUseEndfFileChanged;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 3.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  Future<void> _openPeriodicTable(BuildContext context) async {
    final pickedElement = await Navigator.of(context).push<PeriodicElementData>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => PeriodicTablePicker(
          initialAtomicNumber: selectedElement.atomicNumber,
        ),
      ),
    );

    if (pickedElement != null) {
      onElementChanged(pickedElement);
    }
  }

  bool _checkEndfExists(String relativePath) {
    final resolved = resolveRepoRelativePath(relativePath);
    return File(resolved).existsSync();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    final isotopes = IsotopeCatalogData.forAtomicNumber(
      selectedElement.atomicNumber,
    );
    final endfPath = selectedIsotope.buildEndfFilePath();
    final endfAvailable = _checkEndfExists(endfPath);
    final effectiveUseEndf = endfAvailable && useEndfFile;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: _sharpRadius,
        border: Border.all(color: ink, width: _borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: simColors.primaryPathSoft,
                  borderRadius: _sharpRadius,
                  border: Border.all(color: ink, width: _borderWidth),
                  boxShadow: [
                    BoxShadow(
                      color: ink,
                      offset: const Offset(_shadowOffset, _shadowOffset),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${selectedElement.atomicNumber}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedElement.symbol,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: ink,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selectedIsotope.label} · ${selectedElement.name}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'A = ${selectedIsotope.atomicMassA.toStringAsFixed(3)} · $endfPath',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: ink.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _BrutalSelectButton(
                onPressed: () => _openPeriodicTable(context),
                backgroundColor: simColors.primaryPathSoft,
                borderColor: ink,
                textColor: ink,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _BrutalEndfCheckboxRow(
            checked: effectiveUseEndf,
            available: endfAvailable,
            endfPath: endfPath,
            activeFill: simColors.primaryPathSoft,
            checkBoxFill: simColors.primaryPath,
            unavailableFill: simColors.secondaryChannelSoft,
            surfaceColor: colorScheme.surface,
            inkColor: ink,
            onChanged: endfAvailable ? onUseEndfFileChanged : null,
          ),
          const SizedBox(height: 8),
          Text(
            isotopes.length <= 1
                ? 'Single isotope auto-selected'
                : '${isotopes.length} isotopes available',
            style: theme.textTheme.bodySmall?.copyWith(
              color: ink.withValues(alpha: 0.75),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isotopes.length > 1) ...[
            const SizedBox(height: 10),
            Text(
              'SELECT ISOTOPE:',
              style: theme.textTheme.labelSmall?.copyWith(
                color: ink,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: isotopes.map((iso) {
                final isSelected =
                    iso.label == selectedIsotope.label &&
                    iso.massNumber == selectedIsotope.massNumber;
                return _BrutalIsotopeChip(
                  label: '${iso.label} (A=${iso.atomicMassA})',
                  selected: isSelected,
                  selectedColor: simColors.primaryPath,
                  unselectedColor: colorScheme.surface,
                  inkColor: ink,
                  onTap: () => onIsotopeChanged(iso),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _BrutalEndfCheckboxRow extends StatelessWidget {
  const _BrutalEndfCheckboxRow({
    required this.checked,
    required this.available,
    required this.endfPath,
    required this.activeFill,
    required this.checkBoxFill,
    required this.unavailableFill,
    required this.surfaceColor,
    required this.inkColor,
    required this.onChanged,
  });

  final bool checked;
  final bool available;
  final String endfPath;
  final Color activeFill;
  final Color checkBoxFill;
  final Color unavailableFill;
  final Color surfaceColor;
  final Color inkColor;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rowBg = !available
        ? unavailableFill.withValues(alpha: 0.45)
        : checked
        ? activeFill
        : surfaceColor;

    return InkWell(
      onTap: onChanged != null ? () => onChanged!(!checked) : null,
      borderRadius: ParticleSelectorField._sharpRadius,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: rowBg,
          borderRadius: ParticleSelectorField._sharpRadius,
          border: Border.all(color: inkColor, width: 1.75),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: !available
                    ? surfaceColor.withValues(alpha: 0.6)
                    : checked
                    ? checkBoxFill
                    : surfaceColor,
                borderRadius: const BorderRadius.all(Radius.circular(3)),
                border: Border.all(
                  color: available
                      ? inkColor
                      : inkColor.withValues(alpha: 0.45),
                  width: 2.0,
                ),
              ),
              child: checked
                  ? Icon(Icons.check_rounded, size: 15, color: inkColor)
                  : !available
                  ? Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: inkColor.withValues(alpha: 0.55),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Use ENDF Evaluation File',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: available
                          ? inkColor
                          : inkColor.withValues(alpha: 0.65),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    available
                        ? 'Found: $endfPath'
                        : 'File not found in endf_files/',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: inkColor.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrutalSelectButton extends StatelessWidget {
  const _BrutalSelectButton({
    required this.onPressed,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: ParticleSelectorField._sharpRadius,
        side: BorderSide(
          color: borderColor,
          width: ParticleSelectorField._borderWidth,
        ),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: ParticleSelectorField._sharpRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.grid_view_rounded, size: 16, color: textColor),
              const SizedBox(width: 6),
              Text(
                'SELECT',
                style: TextStyle(
                  color: textColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrutalIsotopeChip extends StatelessWidget {
  const _BrutalIsotopeChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.unselectedColor,
    required this.inkColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final Color unselectedColor;
  final Color inkColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: selected
            ? Matrix4.translationValues(1.5, 1.5, 0)
            : Matrix4.identity(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? selectedColor : unselectedColor,
          borderRadius: ParticleSelectorField._sharpRadius,
          border: Border.all(color: inkColor, width: selected ? 2.0 : 1.75),
          boxShadow: [
            BoxShadow(
              color: inkColor,
              offset: selected ? const Offset(1, 1) : const Offset(2.5, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: inkColor,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
