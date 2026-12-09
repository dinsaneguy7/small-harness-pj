import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/domain/models/agent.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';
import 'package:smar/ui/features/chats/chats_screen.dart';

class BuildScreen extends StatelessWidget {
  const BuildScreen({
    super.key,
    required this.agentRepository,
    required this.onOpenBuilder,
    required this.onOpenChat,
    required this.onCreateTemplate,
  });

  final AgentRepository agentRepository;
  final VoidCallback onOpenBuilder;
  final ValueChanged<String> onOpenChat;
  final ValueChanged<AgentTemplate> onCreateTemplate;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return AnimatedBuilder(
      animation: agentRepository,
      builder: (context, _) {
        final created = agentRepository.userAgents;
        final n = created.length;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Build',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.6,
                          color: c.text,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '$n ${n == 1 ? 'agent' : 'agents'}',
                    style: TextStyle(fontSize: 14, color: c.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: c.soft,
                      borderRadius: BorderRadius.circular(SmarTheme.radius),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          label:
                              'Build flow: describe, draft, approve, live',
                          image: true,
                          child: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(SmarTheme.radius),
                            child: Container(
                              decoration: BoxDecoration(
                                color: c.canvas,
                                border: Border.all(color: c.line),
                                borderRadius:
                                    BorderRadius.circular(SmarTheme.radius),
                              ),
                              child: Image.asset(
                                'assets/illustrations/diagram-build-flow.png',
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) => Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    'Describe → Draft → Approve → Live',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: c.text2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SmarPrimaryButton(
                          label: 'Start a build',
                          expand: true,
                          onPressed: onOpenBuilder,
                        ),
                      ],
                    ),
                  ),
                  const SmarSectionLabel('Templates'),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: agentRepository.templates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final tpl = agentRepository.templates[index];
                        return TemplateRailCard(
                          template: tpl,
                          onTap: () => _openTemplateSheet(context, tpl),
                        );
                      },
                    ),
                  ),
                  const SmarSectionLabel('Your agents'),
                  for (var i = 0; i < created.length; i++)
                    InkWell(
                      onTap: () => onOpenChat(created[i].id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 72),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          border: i < created.length - 1
                              ? Border(bottom: BorderSide(color: c.line))
                              : null,
                        ),
                        child: Row(
                          children: [
                            AgentAvatar(agent: created[i], size: 56),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    created[i].name,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: c.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    created[i].role,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${created[i].memoryCount} files',
                              style: TextStyle(fontSize: 12, color: c.muted),
                            ),
                          ],
                        ),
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
    final exists = agentRepository.agentById(tpl.agentId) != null;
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
            _RowLine(label: 'Role', value: tpl.note, c: c),
            _RowLine(
              label: 'Memory',
              value: 'Its own files in your workspace',
              c: c,
            ),
            _RowLine(
              label: 'Access',
              value: 'Reads workspace · writes on request',
              c: c,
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
                            onCreateTemplate(tpl);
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

class _RowLine extends StatelessWidget {
  const _RowLine({required this.label, required this.value, required this.c});

  final String label;
  final String value;
  final SmarColors c;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 14, color: c.text)),
          ),
        ],
      ),
    );
  }
}
