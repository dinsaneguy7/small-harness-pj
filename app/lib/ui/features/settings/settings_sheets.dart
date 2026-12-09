import 'package:flutter/material.dart';

import 'package:smar/data/repositories/agent_repository.dart';
import 'package:smar/data/repositories/settings_repository.dart';
import 'package:smar/domain/models/agent.dart';
import 'package:smar/domain/models/provider_config.dart';
import 'package:smar/ui/core/theme/smar_theme.dart';
import 'package:smar/ui/core/widgets/smar_common.dart';

void openProviderSheet(
  BuildContext context,
  SettingsRepository settingsRepo,
) {
  showSmarSheet<void>(
    context: context,
    title: 'Provider',
    subtitle: 'Which model provider every agent talks to.',
    builder: (sheetCtx) {
      return AnimatedBuilder(
        animation: settingsRepo,
        builder: (_, _) {
          final current = settingsRepo.settings.providerId;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in kModelProviders) ...[
                SmarRadioRow(
                  title: p.name,
                  subtitle: '${p.models.length} models',
                  selected: p.id == current,
                  onTap: () async {
                    await settingsRepo.setProvider(p.id);
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    if (context.mounted) {
                      showSmarToast(context, '${p.name} selected');
                    }
                  },
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 10),
              SmarSecondaryButton(
                label: 'Done',
                expand: true,
                onPressed: () => Navigator.of(sheetCtx).pop(),
              ),
            ],
          );
        },
      );
    },
  );
}

void openModelSheet(
  BuildContext context,
  SettingsRepository settingsRepo,
) {
  final settings = settingsRepo.settings;
  final prov = providerById(settings.providerId);
  final urlCtrl = TextEditingController(
    text: prov.id == 'local' ? settings.ollamaUrl : settings.customEndpointUrl,
  );
  final customModelCtrl = TextEditingController(text: settings.customModelName);

  showSmarSheet<void>(
    context: context,
    title: 'Model',
    subtitle: 'Model used by new conversations and per-agent overrides.',
    builder: (sheetCtx) {
      final c = sheetCtx.smar;
      return AnimatedBuilder(
        animation: settingsRepo,
        builder: (_, _) {
          final current = settingsRepo.settings.model;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final m in prov.models) ...[
                SmarRadioRow(
                  title: m,
                  selected: m == current,
                  onTap: () async {
                    await settingsRepo.setModel(m);
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    if (context.mounted) {
                      showSmarToast(context, 'Model set to $m');
                    }
                  },
                ),
                const SizedBox(height: 6),
              ],
              if (prov.id == 'local' || prov.id == 'custom') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  decoration: InputDecoration(
                    labelText: prov.id == 'local'
                        ? 'Ollama chat endpoint'
                        : 'OpenAI-compatible endpoint URL',
                    hintText: prov.defaultEndpoint,
                    filled: true,
                    fillColor: c.soft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(SmarTheme.radius),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (prov.id == 'custom') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: customModelCtrl,
                    decoration: InputDecoration(
                      labelText: 'Custom model ID',
                      filled: true,
                      fillColor: c.soft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SmarTheme.radius),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SmarPrimaryButton(
                  label: 'Save endpoint',
                  expand: true,
                  onPressed: () async {
                    if (prov.id == 'local') {
                      await settingsRepo.setOllamaUrl(urlCtrl.text);
                    } else {
                      await settingsRepo.setCustomEndpoint(
                        url: urlCtrl.text,
                        modelName: customModelCtrl.text,
                      );
                    }
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    if (context.mounted) {
                      showSmarToast(context, 'Endpoint saved');
                    }
                  },
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
              SmarSecondaryButton(
                label: 'Done',
                expand: true,
                onPressed: () => Navigator.of(sheetCtx).pop(),
              ),
            ],
          );
        },
      );
    },
  );
}

void openAgentModelSheet(
  BuildContext context,
  SettingsRepository settingsRepo,
  Agent agent,
) {
  final prov = providerById(settingsRepo.settings.providerId);
  showSmarSheet<void>(
    context: context,
    title: '${agent.name} model',
    subtitle: 'Model used when this agent runs, instead of the default.',
    builder: (sheetCtx) {
      return AnimatedBuilder(
        animation: settingsRepo,
        builder: (_, _) {
          final current = settingsRepo.settings.modelForAgent(agent.id);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final m in prov.models) ...[
                SmarRadioRow(
                  title: m,
                  subtitle: m == current ? 'Active' : null,
                  selected: m == current,
                  onTap: () async {
                    await settingsRepo.setAgentModel(agent.id, m);
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  },
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 10),
              SmarSecondaryButton(
                label: 'Done',
                expand: true,
                onPressed: () => Navigator.of(sheetCtx).pop(),
              ),
            ],
          );
        },
      );
    },
  );
}

void openApiKeysSheet(
  BuildContext context,
  SettingsRepository settingsRepo,
) {
  final controllers = <String, TextEditingController>{
    for (final p in kModelProviders) p.id: TextEditingController(),
  };
  final revealed = <String, bool>{
    for (final p in kModelProviders) p.id: false,
  };

  showSmarSheet<void>(
    context: context,
    title: 'API Keys',
    subtitle: 'Keys are stored locally on this device and never leave it.',
    builder: (sheetCtx) {
      final c = sheetCtx.smar;
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return AnimatedBuilder(
            animation: settingsRepo,
            builder: (_, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final p in kModelProviders) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.soft,
                        borderRadius: BorderRadius.circular(SmarTheme.radius),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: controllers[p.id],
                                  obscureText: !(revealed[p.id] ?? false),
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: c.text,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Enter API key',
                                    hintStyle: TextStyle(color: c.muted),
                                    filled: true,
                                    fillColor: c.canvas,
                                    contentPadding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        SmarTheme.radius,
                                      ),
                                      borderSide: BorderSide(color: c.line),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: () => setSheetState(
                                  () => revealed[p.id] =
                                      !(revealed[p.id] ?? false),
                                ),
                                tooltip: 'Show or hide ${p.name} key',
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: Icon(
                                  (revealed[p.id] ?? false)
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: c.muted,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 4),
                              SmarSecondaryButton(
                                label: 'Save',
                                compact: true,
                                onPressed: () async {
                                  final val =
                                      controllers[p.id]?.text.trim() ?? '';
                                  if (val.isEmpty) return;
                                  await settingsRepo.saveApiKey(p.id, val);
                                  controllers[p.id]?.clear();
                                  if (context.mounted) {
                                    showSmarToast(
                                      context,
                                      '${p.name} key saved',
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Builder(
                            builder: (_) {
                              final savedKey = settingsRepo.apiKeyFor(p.id);
                              final suffix = savedKey.length >= 4
                                  ? savedKey.substring(savedKey.length - 4)
                                  : savedKey;
                              return Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      savedKey.isNotEmpty
                                          ? 'Saved — ends in $suffix'
                                          : 'Not set',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.muted,
                                      ),
                                    ),
                                  ),
                                  if (savedKey.isNotEmpty)
                                    TextButton(
                                      onPressed: () async {
                                        await settingsRepo.saveApiKey(p.id, '');
                                        if (context.mounted) {
                                          showSmarToast(
                                            context,
                                            '${p.name} key cleared',
                                          );
                                        }
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: c.accent,
                                        minimumSize: const Size(48, 48),
                                      ),
                                      child: const Text('Clear'),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  SmarSecondaryButton(
                    label: 'Done',
                    expand: true,
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

void openDefaultAgentSheet(
  BuildContext context,
  SettingsRepository settingsRepo,
  AgentRepository agentRepo,
) {
  showSmarSheet<void>(
    context: context,
    title: 'Default agent',
    subtitle: 'Which agent opens first when you open the app.',
    builder: (sheetCtx) {
      final options = agentRepo.userAgents;
      final current = settingsRepo.settings.defaultAgentId;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final a in options) ...[
            SmarRadioRow(
              title: a.name,
              subtitle: a.role,
              selected: a.id == current,
              onTap: () async {
                await settingsRepo.setDefaultAgent(a.id);
                if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                if (context.mounted) {
                  showSmarToast(context, 'Default agent updated');
                }
              },
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 10),
          SmarSecondaryButton(
            label: 'Close',
            expand: true,
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
        ],
      );
    },
  );
}
