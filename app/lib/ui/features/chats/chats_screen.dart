import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/domain/models/agent.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({
    super.key,
    required this.agentRepository,
    required this.onOpenChat,
    required this.onGoBuild,
    required this.onCreateTemplate,
  });

  final AgentRepository agentRepository;
  final ValueChanged<String> onOpenChat;
  final VoidCallback onGoBuild;
  final ValueChanged<AgentTemplate> onCreateTemplate;

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  bool _searchOpen = false;
  String _filter = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _filter = '';
        _searchController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return AnimatedBuilder(
      animation: widget.agentRepository,
      builder: (context, _) {
        final builderAgent = widget.agentRepository.agentById('builder');
        final builderUnread = builderAgent?.unread ?? 0;
        final query = _filter.trim().toLowerCase();
        final list = widget.agentRepository.agents.where((a) {
          if (a.id == 'builder') return false;
          if (query.isEmpty) return true;
          return a.name.toLowerCase().contains(query) ||
              a.role.toLowerCase().contains(query);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SmarBrandMark(size: 26),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'SMAR',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                            color: c.text,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _toggleSearch,
                        tooltip: 'Search agents',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          _searchOpen ? Icons.close : Icons.search,
                          color: c.artInk,
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onGoBuild,
                        tooltip: 'Create a new agent',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(Icons.add, color: c.artInk),
                      ),
                    ],
                  ),
                  if (_searchOpen) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      autofocus: true,
                      onChanged: (v) => setState(() => _filter = v),
                      textInputAction: TextInputAction.search,
                      style: TextStyle(fontSize: 16, color: c.text),
                      decoration: InputDecoration(
                        hintText: 'Search agents',
                        hintStyle: TextStyle(color: c.muted),
                        filled: true,
                        fillColor: c.soft,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(SmarTheme.radius),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                children: [
                  _AgentBuilderHero(
                    unread: builderUnread,
                    onOpenBuilder: () => widget.onOpenChat('builder'),
                  ),
                  const SmarSectionLabel('Conversations'),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          const EmptyAgentsArt(),
                          const SizedBox(height: 8),
                          Text(
                            'No agents match',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Try another name, or clear the search to see all conversations.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          _ChatAgentRow(
                            agent: list[i],
                            preview:
                                widget.agentRepository.previewFor(list[i].id),
                            onTap: () => widget.onOpenChat(list[i].id),
                            showDivider: i < list.length - 1,
                          ),
                        ],
                      ],
                    ),
                  const SmarSectionLabel('Add an agent'),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.agentRepository.templates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final tpl = widget.agentRepository.templates[index];
                        return TemplateRailCard(
                          template: tpl,
                          onTap: () => _openTemplateSheet(context, tpl),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _openTemplateSheet(BuildContext context, AgentTemplate tpl) {
    final exists = widget.agentRepository.agentById(tpl.agentId) != null;
    showSmarSheet<void>(
      context: context,
      title: tpl.name,
      subtitle:
          '${tpl.note}. The Agent Builder writes the spec, you approve it, then it starts chatting.',
      builder: (sheetCtx) {
        final c = sheetCtx.smar;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SpecPreviewLine(label: 'Role', value: tpl.note, colors: c),
            _SpecPreviewLine(
              label: 'Memory',
              value: 'Its own files in your workspace',
              colors: c,
            ),
            _SpecPreviewLine(
              label: 'Access',
              value: 'Reads workspace · writes on request',
              colors: c,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SmarSecondaryButton(
                    label: 'Not now',
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SmarPrimaryButton(
                    label: exists ? 'Already added' : 'Create agent',
                    onPressed: exists
                        ? null
                        : () {
                            Navigator.of(sheetCtx).pop();
                            widget.onCreateTemplate(tpl);
                          },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AgentBuilderHero extends StatelessWidget {
  const _AgentBuilderHero({
    required this.unread,
    required this.onOpenBuilder,
  });

  final int unread;
  final VoidCallback onOpenBuilder;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HeroBuilderArt(size: 72),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onOpenBuilder,
                      borderRadius: BorderRadius.circular(6),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Agent Builder',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.4,
                                  color: c.text,
                                ),
                              ),
                            ),
                            if (unread > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                constraints: const BoxConstraints(
                                  minWidth: 20,
                                  minHeight: 20,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: c.accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$unread',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.onAccent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Describe the agent you need. It drafts the spec — you approve before it goes live.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: c.text2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SmarPrimaryButton(
            label: 'Start a build',
            onPressed: onOpenBuilder,
          ),
        ],
      ),
    );
  }
}

class _ChatAgentRow extends StatelessWidget {
  const _ChatAgentRow({
    required this.agent,
    required this.preview,
    required this.onTap,
    required this.showDivider,
  });

  final Agent agent;
  final String preview;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: showDivider
              ? Border(bottom: BorderSide(color: c.line, width: 1))
              : null,
        ),
        child: Row(
          children: [
            AgentAvatar(agent: agent, size: 56),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    agent.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: c.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: c.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  agent.time,
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
                if (agent.unread > 0) ...[
                  const SizedBox(height: 4),
                  Container(
                    constraints:
                        const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${agent.unread}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.onAccent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TemplateRailCard extends StatelessWidget {
  const TemplateRailCard({
    super.key,
    required this.template,
    required this.onTap,
  });

  final AgentTemplate template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: false,
        child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
        child: Container(
          width: 172,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.soft,
            borderRadius: BorderRadius.circular(SmarTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.canvas,
                  borderRadius: BorderRadius.circular(SmarTheme.radius),
                ),
                alignment: Alignment.center,
                child: AgentGlyphIcon(artKey: template.art, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                template.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: c.text,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  template.note,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: c.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _SpecPreviewLine extends StatelessWidget {
  const _SpecPreviewLine({
    required this.label,
    required this.value,
    required this.colors,
  });

  final String label;
  final String value;
  final SmarColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: colors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: colors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
