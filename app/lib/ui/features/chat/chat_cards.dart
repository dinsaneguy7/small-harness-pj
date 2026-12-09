import 'package:flutter/material.dart';

import 'package:smar/domain/models/chat_message.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';

class ChatCardWidget extends StatelessWidget {
  const ChatCardWidget({
    super.key,
    required this.card,
    required this.onEditSpec,
    required this.onApproveSpec,
    required this.onOpenFile,
    required this.onResolveProposal,
  });

  final ChatCard card;
  final ValueChanged<DraftSpecCard> onEditSpec;
  final ValueChanged<DraftSpecCard> onApproveSpec;
  final ValueChanged<String> onOpenFile;
  final ValueChanged<bool> onResolveProposal;

  @override
  Widget build(BuildContext context) {
    return switch (card) {
      DraftSpecCard spec => _DraftSpecCardView(
          card: spec,
          onEdit: () => onEditSpec(spec),
          onApprove: () => onApproveSpec(spec),
        ),
      MemorySavedCard mem => _MemorySavedCardView(
          card: mem,
          onOpenFile: () => onOpenFile(mem.fileId),
        ),
      VerdictCard verdict => _VerdictCardView(card: verdict),
      OutfitCard outfit => _OutfitCardView(card: outfit),
      WriteProposalCard prop => _WriteProposalCardView(
          card: prop,
          onSave: () => onResolveProposal(true),
          onDiscard: () => onResolveProposal(false),
          onOpenFile: () => onOpenFile(prop.fileId),
        ),
    };
  }
}

class _DraftSpecCardView extends StatelessWidget {
  const _DraftSpecCardView({
    required this.card,
    required this.onEdit,
    required this.onApprove,
  });

  final DraftSpecCard card;
  final VoidCallback onEdit;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'DRAFT SPEC',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.96,
                    color: c.muted,
                  ),
                ),
              ),
              _StatusDotLabel(label: card.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            card.name,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.4,
              color: c.text,
            ),
          ),
          const SizedBox(height: 12),
          for (final row in card.rows) _SpecRow(entry: row),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SmarSecondaryButton(
                  label: 'Edit spec',
                  compact: true,
                  onPressed: onEdit,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SmarPrimaryButton(
                  label: card.actionLabel,
                  compact: true,
                  onPressed: onApprove,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemorySavedCardView extends StatelessWidget {
  const _MemorySavedCardView({
    required this.card,
    required this.onOpenFile,
  });

  final MemorySavedCard card;
  final VoidCallback onOpenFile;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.headerLabel.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.96,
                    color: c.muted,
                  ),
                ),
              ),
              _StatusDotLabel(label: card.fileName),
            ],
          ),
          const SizedBox(height: 12),
          for (final row in card.rows) _SpecRow(entry: row),
          if (card.chips.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final chip in card.chips) SmarChip(label: chip),
              ],
            ),
          ],
          const SizedBox(height: 12),
          SmarSecondaryButton(
            label: 'Open file',
            compact: true,
            expand: true,
            onPressed: onOpenFile,
          ),
        ],
      ),
    );
  }
}

class _WriteProposalCardView extends StatelessWidget {
  const _WriteProposalCardView({
    required this.card,
    required this.onSave,
    required this.onDiscard,
    required this.onOpenFile,
  });

  final WriteProposalCard card;
  final VoidCallback onSave;
  final VoidCallback onDiscard;
  final VoidCallback onOpenFile;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    final statusLabel = switch (card.status) {
      ProposalStatus.pending => 'Pending approval',
      ProposalStatus.saved => 'Saved',
      ProposalStatus.discarded => 'Discarded',
    };
    return Container(
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'WORKSPACE UPDATE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.96,
                    color: c.muted,
                  ),
                ),
              ),
              _StatusDotLabel(label: statusLabel),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${card.fileName} — ${card.summary}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: c.text,
            ),
          ),
          const SizedBox(height: 10),
          for (final row in card.rows) _SpecRow(entry: row),
          if (card.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              card.notes,
              style: TextStyle(fontSize: 13, color: c.text2),
            ),
          ],
          const SizedBox(height: 12),
          if (card.status == ProposalStatus.pending)
            Row(
              children: [
                Expanded(
                  child: SmarSecondaryButton(
                    label: 'Discard',
                    compact: true,
                    onPressed: onDiscard,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SmarPrimaryButton(
                    label: 'Save to workspace',
                    compact: true,
                    onPressed: onSave,
                  ),
                ),
              ],
            )
          else if (card.status == ProposalStatus.saved)
            SmarSecondaryButton(
              label: 'Open ${card.fileName}',
              compact: true,
              expand: true,
              onPressed: onOpenFile,
            ),
        ],
      ),
    );
  }
}

class _VerdictCardView extends StatelessWidget {
  const _VerdictCardView({required this.card});

  final VerdictCard card;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            card.label.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.96,
              color: c.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            card.text,
            style: TextStyle(fontSize: 16, height: 1.5, color: c.text),
          ),
          if (card.chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < card.chips.length; i++)
                  SmarChip(
                    label: card.chips[i],
                    accented: i == card.accentChipIndex,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OutfitCardView extends StatelessWidget {
  const _OutfitCardView({required this.card});

  final OutfitCard card;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            card.title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.96,
              color: c.muted,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 300;
              if (narrow) {
                return Column(
                  children: [
                    for (final item in card.items) ...[
                      _OutfitTile(item: item),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < card.items.length; i++) ...[
                      Expanded(child: _OutfitTile(item: card.items[i])),
                      if (i < card.items.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OutfitTile extends StatelessWidget {
  const _OutfitTile({required this.item});

  final OutfitAdjustmentItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: c.canvas,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 88,
            width: double.infinity,
            decoration: BoxDecoration(
              color: c.soft,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: GarmentIllustration(garment: item.garment, size: 64),
          ),
          const SizedBox(height: 6),
          Text(
            item.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
              color: c.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.note,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: c.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.entry});

  final SpecEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              entry.label,
              style: TextStyle(fontSize: 14, color: c.muted),
            ),
          ),
          Expanded(
            child: Text(
              entry.value,
              style: TextStyle(fontSize: 14, height: 1.45, color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDotLabel extends StatelessWidget {
  const _StatusDotLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: c.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: c.text,
          ),
        ),
      ],
    );
  }
}
