import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/document_item.dart';

/// 3-column Pinned Quick-Access Strip (`card-interactive-2` from docs/DESIGN.md).
class PinnedStrip extends StatelessWidget {
  const PinnedStrip({
    super.key,
    required this.documents,
    required this.onOpenDocument,
  });

  final List<DocumentItem> documents;
  final ValueChanged<DocumentItem> onOpenDocument;

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return const SizedBox.shrink();
    }

    final items = documents.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PINNED',
          style: DocVaultTypography.labelSm(
            color: DocVaultColors.onSurfaceMuted,
          ).copyWith(letterSpacing: 0.8),
        ),
        const SizedBox(height: DocVaultSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: DocVaultSpacing.sm),
                Expanded(
                  child: i < items.length
                      ? _PinnedTile(
                          document: items[i],
                          onTap: () => onOpenDocument(items[i]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PinnedTile extends StatelessWidget {
  const _PinnedTile({
    required this.document,
    required this.onTap,
  });

  final DocumentItem document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final catStyle = DocVaultCategoryStyle.of(document.category);

    return Container(
      constraints: const BoxConstraints(minHeight: 92),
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
            padding: const EdgeInsets.all(DocVaultSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: catStyle.background,
                        borderRadius: BorderRadius.circular(DocVaultRadii.sm),
                      ),
                      child: Icon(
                        catStyle.icon,
                        size: 18,
                        color: catStyle.foreground,
                      ),
                    ),
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: DocVaultColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: DocVaultSpacing.sm),
                Text(
                  document.title,
                  style: DocVaultTypography.titleMd().copyWith(height: 1.25),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
