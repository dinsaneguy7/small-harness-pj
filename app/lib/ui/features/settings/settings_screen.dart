import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/settings_repository.dart';
import 'package:smar/data/repositories/workspace_repository.dart';
import 'package:smar/domain/models/provider_config.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';
import 'package:smar/ui/core/widgets/smar_illustrations.dart';
import 'settings_sheets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsRepository,
    required this.workspaceRepository,
    required this.agentRepository,
    required this.onGoWorkspace,
  });

  final SettingsRepository settingsRepository;
  final WorkspaceRepository workspaceRepository;
  final AgentRepository agentRepository;
  final VoidCallback onGoWorkspace;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return AnimatedBuilder(
      animation: Listenable.merge([
        settingsRepository,
        workspaceRepository,
        agentRepository,
      ]),
      builder: (context, _) {
        final s = settingsRepository.settings;
        final prov = providerById(s.providerId);
        final keyCount = settingsRepository.configuredKeyCount;
        final defaultAgent = agentRepository.agentById(s.defaultAgentId);
        final agents = agentRepository.userAgents;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 12),
              child: Semantics(
                header: true,
                child: Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.6,
                    color: c.text,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
                children: [
                  // Brand card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: c.soft,
                      borderRadius: BorderRadius.circular(SmarTheme.radius),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: c.canvas,
                            borderRadius:
                                BorderRadius.circular(SmarTheme.radius),
                          ),
                          alignment: Alignment.center,
                          child: const SmarBrandMark(size: 32),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SMAR',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  color: c.text,
                                ),
                              ),
                              Text(
                                'Small Harness · local-first',
                                style: TextStyle(fontSize: 14, color: c.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Profile
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 20, 0, 4),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.soft,
                            borderRadius:
                                BorderRadius.circular(SmarTheme.radius),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.person_outline, color: c.artInk),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'You',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: c.text,
                                ),
                              ),
                              Text(
                                'Personal workspace · on this phone',
                                style: TextStyle(fontSize: 14, color: c.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Workspace section
                  const SmarSectionLabel('Workspace'),
                  _SettingsPanel(
                    children: [
                      _LinkRow(
                        icon: Icons.folder_outlined,
                        label: 'Files and storage',
                        value: '${workspaceRepository.files.length} files',
                        onTap: onGoWorkspace,
                      ),
                      _SwitchRow(
                        icon: Icons.download_outlined,
                        label: 'Agents can write to workspace',
                        value: s.writesEnabled,
                        onChanged: (v) async {
                          await settingsRepository.setWritesEnabled(v);
                          if (context.mounted) {
                            showSmarToast(
                              context,
                              v
                                  ? 'Agents may write to your workspace'
                                  : 'Agents can no longer write to your workspace',
                            );
                          }
                        },
                      ),
                      _SwitchRow(
                        icon: Icons.verified_user_outlined,
                        label: 'Confirm before an agent saves',
                        value: s.confirmBeforeSave,
                        onChanged: (v) async {
                          await settingsRepository.setConfirmBeforeSave(v);
                          if (context.mounted) {
                            showSmarToast(
                              context,
                              v
                                  ? 'You will be asked before every save'
                                  : 'Saves happen without asking',
                            );
                          }
                        },
                      ),
                    ],
                  ),

                  // Models & Providers
                  const SmarSectionLabel('Models & Providers'),
                  _SettingsPanel(
                    children: [
                      _LinkRow(
                        icon: Icons.hub_outlined,
                        label: 'Provider',
                        value: prov.name,
                        onTap: () =>
                            openProviderSheet(context, settingsRepository),
                      ),
                      _LinkRow(
                        icon: Icons.view_in_ar_outlined,
                        label: 'Model',
                        value: s.providerId == 'custom'
                            ? s.customModelName
                            : s.model,
                        onTap: () => openModelSheet(context, settingsRepository),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Parameters',
                              style: TextStyle(fontSize: 16, color: c.text),
                            ),
                            const SizedBox(height: 10),
                            _ParamStepperRow(
                              label: 'Temperature',
                              valueText: s.temperature.toStringAsFixed(1),
                              onDecrement: () => settingsRepository
                                  .stepParameter('temperature', -0.1),
                              onIncrement: () => settingsRepository
                                  .stepParameter('temperature', 0.1),
                            ),
                            const SizedBox(height: 8),
                            _ParamStepperRow(
                              label: 'MaxTokens',
                              valueText: '${s.maxTokens}',
                              onDecrement: () => settingsRepository
                                  .stepParameter('maxTokens', -256),
                              onIncrement: () => settingsRepository
                                  .stepParameter('maxTokens', 256),
                            ),
                            const SizedBox(height: 8),
                            _ParamStepperRow(
                              label: 'TopP',
                              valueText: s.topP.toStringAsFixed(2),
                              onDecrement: () => settingsRepository
                                  .stepParameter('topP', -0.05),
                              onIncrement: () => settingsRepository
                                  .stepParameter('topP', 0.05),
                            ),
                          ],
                        ),
                      ),
                      _LinkRow(
                        icon: Icons.key_outlined,
                        label: 'API keys',
                        value: keyCount > 0
                            ? '$keyCount of ${kModelProviders.length} set'
                            : 'None set',
                        onTap: () =>
                            openApiKeysSheet(context, settingsRepository),
                      ),
                    ],
                  ),

                  // Per-agent models
                  const SmarSectionLabel('Agent models'),
                  _SettingsPanel(
                    children: [
                      for (final agent in agents)
                        InkWell(
                          onTap: () => openAgentModelSheet(
                            context,
                            settingsRepository,
                            agent,
                          ),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 56),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                AgentAvatar(agent: agent, size: 34),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        agent.name,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: c.text,
                                        ),
                                      ),
                                      Text(
                                        s.modelForAgent(agent.id),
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
                                Icon(
                                  Icons.chevron_right,
                                  color: c.muted,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),

                  // Preferences
                  const SmarSectionLabel('Preferences'),
                  _SettingsPanel(
                    children: [
                      _LinkRow(
                        icon: Icons.person_outline,
                        label: 'Default agent',
                        value: defaultAgent?.name ?? 'Fashion Helper',
                        onTap: () => openDefaultAgentSheet(
                          context,
                          settingsRepository,
                          agentRepository,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Response length',
                              style: TextStyle(fontSize: 16, color: c.text),
                            ),
                            const SizedBox(height: 8),
                            _SegmentedRow<ResponseLength>(
                              selected: s.responseLength,
                              options: const [
                                (ResponseLength.short, 'Short'),
                                (ResponseLength.balanced, 'Balanced'),
                                (ResponseLength.detailed, 'Detailed'),
                              ],
                              onSelect: settingsRepository.setResponseLength,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Appearance',
                              style: TextStyle(fontSize: 16, color: c.text),
                            ),
                            const SizedBox(height: 8),
                            _SegmentedRow<AppThemePreference>(
                              selected: s.themePreference,
                              options: const [
                                (AppThemePreference.system, 'System'),
                                (AppThemePreference.light, 'Light'),
                                (AppThemePreference.dark, 'Dark'),
                              ],
                              onSelect: settingsRepository.setThemePreference,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // About
                  const SmarSectionLabel('About'),
                  _SettingsPanel(
                    children: [
                      const _StaticRow(
                        icon: Icons.info_outline,
                        label: 'Version',
                        value: '0.4 · local-first',
                      ),
                      const _StaticRow(
                        icon: Icons.shield_outlined,
                        label: 'Data',
                        value: 'Stays on this phone',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.soft,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _RowLeadingIcon extends StatelessWidget {
  const _RowLeadingIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: c.canvas,
        borderRadius: BorderRadius.circular(7),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 17, color: c.artInk),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            _RowLeadingIcon(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 16, color: c.text),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 18, color: c.muted),
          ],
        ),
      ),
    );
  }
}

class _StaticRow extends StatelessWidget {
  const _StaticRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          _RowLeadingIcon(icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 16, color: c.text)),
          ),
          Text(value, style: TextStyle(fontSize: 14, color: c.muted)),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            _RowLeadingIcon(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(fontSize: 16, color: c.text)),
            ),
            Semantics(
              label: label,
              child: Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: SmarPalette.paper,
                activeTrackColor: c.accent,
                inactiveThumbColor: SmarPalette.paper,
                inactiveTrackColor: c.lineStrong,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParamStepperRow extends StatelessWidget {
  const _ParamStepperRow({
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 14, color: c.text2),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: c.canvas,
            borderRadius: BorderRadius.circular(SmarTheme.radius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onDecrement,
                tooltip: 'Decrease $label',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(Icons.remove, size: 18, color: c.text),
              ),
              SizedBox(
                width: 60,
                child: Text(
                  valueText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
              ),
              IconButton(
                onPressed: onIncrement,
                tooltip: 'Increase $label',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(Icons.add, size: 18, color: c.text),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentedRow<T> extends StatelessWidget {
  const _SegmentedRow({
    required this.selected,
    required this.options,
    required this.onSelect,
  });

  final T selected;
  final List<(T, String)> options;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.smar;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.soft2,
        borderRadius: BorderRadius.circular(SmarTheme.radius),
      ),
      child: Row(
        children: [
          for (final opt in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: opt.$1 == selected,
                label: opt.$2,
                child: InkWell(
                  onTap: () => onSelect(opt.$1),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: opt.$1 == selected ? c.canvas : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      opt.$2,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: opt.$1 == selected ? c.text : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
