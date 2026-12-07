import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/document_item.dart';

/// Primary elevated document card (`card-action` from docs/DESIGN.md).
class DocCard extends StatelessWidget {
  const DocCard({
    super.key,
    required this.document,
    required this.onTap,
    required this.onTogglePin,
    required this.onShare,
    required this.onCopyRef,
  });

  final DocumentItem document;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onShare;
  final ValueChanged<String> onCopyRef;

  @override
  Widget build(BuildContext context) {
    final catStyle = DocVaultCategoryStyle.of(document.category);
    final status = document.expiryStatus();
    final statusText = document.statusLabel();
    final statusStyle = DocVaultStatusStyle.of(status);
    final ref = document.refNumber?.trim();

    return Container(
      decoration: BoxDecoration(
        color: DocVaultColors.surface,
        borderRadius: BorderRadius.circular(DocVaultRadii.lg),
        border: Border.all(color: DocVaultColors.outline),
        boxShadow: DocVaultShadows.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(DocVaultRadii.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DocVaultRadii.lg),
          child: Padding(
            padding: const EdgeInsets.all(DocVaultSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: DocVaultSpacing.sm,
                              vertical: DocVaultSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: catStyle.background,
                              borderRadius:
                                  BorderRadius.circular(DocVaultRadii.full),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  catStyle.icon,
                                  size: 15,
                                  color: catStyle.foreground,
                                ),
                                const SizedBox(width: DocVaultSpacing.xs),
                                Flexible(
                                  child: Text(
                                    document.docType,
                                    style: DocVaultTypography.labelSm(
                                      color: catStyle.foreground,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: DocVaultSpacing.xs),
                          Text(
                            document.title,
                            style: DocVaultTypography.titleLg(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DocVaultSpacing.sm),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _CardIconButton(
                          icon: document.isPinned
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          tooltip: document.isPinned
                              ? 'Unpin ${document.title}'
                              : 'Pin ${document.title}',
                          background: document.isPinned
                              ? DocVaultColors.primarySoft
                              : DocVaultColors.surfaceMuted,
                          foreground: document.isPinned
                              ? DocVaultColors.primary
                              : DocVaultColors.onSurfaceMuted,
                          onPressed: onTogglePin,
                        ),
                        const SizedBox(width: DocVaultSpacing.xs),
                        _CardIconButton(
                          icon: Icons.share_outlined,
                          tooltip: 'Share ${document.title}',
                          background: DocVaultColors.surfaceMuted,
                          foreground: DocVaultColors.onSurfaceMuted,
                          onPressed: onShare,
                        ),
                      ],
                    ),
                  ],
                ),
                if (ref != null && ref.isNotEmpty) ...[
                  const SizedBox(height: DocVaultSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DocVaultSpacing.md,
                      vertical: DocVaultSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: DocVaultColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(DocVaultRadii.md),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            ref,
                            style: DocVaultTypography.bodyMd(
                              color: DocVaultColors.onSurfaceMuted,
                              tabular: true,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: DocVaultSpacing.sm),
                        _CopyRefButton(
                          onPressed: () => onCopyRef(ref),
                        ),
                      ],
                    ),
                  ),
                ],
                if (statusText != null && statusStyle != null) ...[
                  const SizedBox(height: DocVaultSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DocVaultSpacing.md,
                      vertical: DocVaultSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: statusStyle.background,
                      borderRadius: BorderRadius.circular(DocVaultRadii.full),
                    ),
                    child: Text(
                      statusText,
                      style: DocVaultTypography.labelMd(
                        color: statusStyle.foreground,
                        tabular: true,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardIconButton extends StatelessWidget {
  const _CardIconButton({
    required this.icon,
    required this.tooltip,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(DocVaultRadii.md),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(DocVaultRadii.md),
            child: SizedBox(
              width: DocVaultSpacing.minTouchTarget,
              height: DocVaultSpacing.minTouchTarget,
              child: Icon(icon, size: 20, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

class _CopyRefButton extends StatelessWidget {
  const _CopyRefButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DocVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DocVaultRadii.md),
        side: const BorderSide(color: DocVaultColors.outline),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(DocVaultRadii.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DocVaultSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DocVaultSpacing.md,
              vertical: DocVaultSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.content_copy_rounded,
                  size: 16,
                  color: DocVaultColors.primary,
                ),
                const SizedBox(width: DocVaultSpacing.xs),
                Text(
                  'Copy',
                  style: DocVaultTypography.labelMd(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
