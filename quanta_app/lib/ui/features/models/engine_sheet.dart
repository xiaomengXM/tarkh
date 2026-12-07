import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/services/native_engine.dart';
import '../../../domain/models/app_language.dart';
import '../../../domain/models/chat_settings.dart';
import '../chat/chat_view_model.dart';
import 'usb_dialog.dart';

class EngineSheet extends StatefulWidget {
  const EngineSheet({super.key, required this.viewModel});

  final ChatViewModel viewModel;

  @override
  State<EngineSheet> createState() => _EngineSheetState();
}

class _EngineSheetState extends State<EngineSheet> {
  ChatViewModel get _vm => widget.viewModel;
  late final _endpoint = TextEditingController(
    text: _vm.settings.endpoint.isNotEmpty
        ? _vm.settings.endpoint
        : 'http://${_vm.settings.host == '::1' ? '[::1]' : _vm.settings.host}:${_vm.settings.port}/v1',
  );
  late final _key = TextEditingController(text: _vm.settings.apiKey);
  late final _model = TextEditingController(
    text: _vm.settings.model == 'local' ? '' : _vm.settings.model,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _vm.refreshMemory();
    });
  }

  @override
  void dispose() {
    _endpoint.dispose();
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final files = await _vm.importModels();
    final model = files.where((file) => !file.isProjector);
    if (model.length == 1 && mounted && _vm.settings.useEmbedded) {
      await _vm.loadModel(model.single);
    }
  }

  Future<void> _chooseProjector(LocalModel model) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          context.tr('Vision projector', 'Projecteur de vision', '视觉投影器'),
        ),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'auto'),
            child: Text(
              context.tr(
                'Choose automatically',
                'Choisir automatiquement',
                '自动选择',
              ),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(
              context.tr(
                'Load as text only',
                'Charger en texte seul',
                '仅以文本模式加载',
              ),
            ),
          ),
          for (final file in _vm.localFiles.where((file) => file.isProjector))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, file.id),
              child: Text(file.name),
            ),
        ],
      ),
    );
    if (selected != null && mounted) {
      await _vm.loadModel(
        model,
        projectorId: selected == 'auto' ? null : selected,
      );
    }
  }

  Future<void> _delete(LocalModel file) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.tr(
            'Remove from the library?',
            'Retirer de la bibliothèque ?',
            '从模型库中移除？',
          ),
        ),
        content: Text(file.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel', 'Annuler', '取消')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              context.tr('Remove the copy', 'Retirer la copie', '移除副本'),
            ),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) await _vm.deleteModel(file);
  }

  void _connect({String? model}) {
    FocusScope.of(context).unfocus();
    _vm.updateSettings(
      _vm.settings.copyWith(
        useEmbedded: false,
        endpoint: _endpoint.text.trim(),
        apiKey: _key.text.trim(),
        model: model ?? _model.text.trim(),
      ),
    );
    _vm.refreshModel();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      minChildSize: 0.48,
      maxChildSize: 0.96,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            return ListView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                24 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'Models and engine',
                          'Modèles et moteur',
                          '模型与引擎',
                        ),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr(
                        'Close models',
                        'Fermer les modèles',
                        '关闭模型管理',
                      ),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                if (_vm.showLocalLibrary) ...[
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(
                          context.tr(
                            'On this phone',
                            'Sur le téléphone',
                            '本机模型',
                          ),
                        ),
                        icon: Icon(Icons.phone_android_outlined),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text(context.tr('Server', 'Serveur', '服务器')),
                        icon: Icon(Icons.dns_outlined),
                      ),
                    ],
                    selected: {_vm.settings.useEmbedded},
                    showSelectedIcon: false,
                    onSelectionChanged: _vm.isLoading || _vm.isImporting
                        ? null
                        : (values) {
                            _vm.updateSettings(
                              _vm.settings.copyWith(useEmbedded: values.single),
                            );
                            if (!values.single) _vm.refreshModel();
                          },
                  ),
                  const SizedBox(height: 16),
                ],
                if (_vm.settings.useEmbedded)
                  ..._localSection(context)
                else
                  ..._serverSection(context),
                if (_vm.engineError case final error?)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: SelectableText(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _localSection(BuildContext context) {
    if (!_vm.nativeAvailable) {
      return [
        Text(
          context.tr(
            'The embedded engine is available in the Android ARM64 APK.',
            'Le moteur embarqué est disponible dans l’APK Android ARM64.',
            '内置引擎可在 Android ARM64 APK 中使用。',
          ),
        ),
      ];
    }
    final busy = _vm.isLoading || _vm.isImporting || _vm.isBenchmarking;
    final active = _vm.localModel;
    final models = _vm.localFiles.where((file) => !file.isProjector).toList();
    final projectors = _vm.localFiles
        .where((file) => file.isProjector)
        .toList();
    final progress = _vm.importProgress;
    return [
      if (_vm.isLoading ||
          _vm.connectionState == EngineConnectionState.connected)
        Card(
          child: Column(
            children: [
              ListTile(
                leading: _vm.isLoading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _vm.supportsVision == true
                            ? Icons.visibility_outlined
                            : Icons.check_circle_outline,
                      ),
                title: Text(_vm.announcedModel),
                subtitle: !_vm.isLoading
                    ? Text(
                        _vm.supportsVision == true
                            ? context.tr(
                                'Vision enabled · ${_vm.projector ?? 'built in'}',
                                'Vision active · ${_vm.projector ?? 'intégrée'}',
                                '已启用视觉 · ${_vm.projector ?? '内置'}',
                              )
                            : context.tr(
                                'Ready for text chat',
                                'Prêt pour le chat texte',
                                '文本对话已就绪',
                              ),
                      )
                    : null,
                trailing: IconButton(
                  tooltip: _vm.isLoading
                      ? context.tr(
                          'Cancel loading',
                          'Annuler le chargement',
                          '取消加载',
                        )
                      : context.tr(
                          'Unload model',
                          'Décharger le modèle',
                          '卸载模型',
                        ),
                  onPressed: _vm.unloadModel,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              ),
              if (!_vm.isLoading)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      context.tr('Open chat', 'Ouvrir le chat', '开始对话'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      if (_vm.usbSession case final session?)
        OutlinedButton.icon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => UsbDialog(session: session),
          ),
          icon: const Icon(Icons.usb_rounded),
          label: Text(context.tr('USB server', 'Serveur USB', 'USB 服务器')),
        ),
      FilledButton.icon(
        onPressed: busy ? null : _import,
        icon: const Icon(Icons.file_open_outlined),
        label: Text(
          context.tr('Import GGUF files', 'Importer des GGUF', '导入 GGUF 文件'),
        ),
      ),
      if (_vm.isImporting) ...[
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: progress?.total == null
              ? null
              : (progress!.bytes / progress.total!).clamp(0.0, 1.0),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                progress?.name ??
                    context.tr(
                      'Selecting files…',
                      'Sélection des fichiers…',
                      '正在选择文件…',
                    ),
                maxLines: 2,
              ),
            ),
            if (progress != null)
              TextButton(
                onPressed: _vm.cancelImport,
                child: Text(context.tr('Cancel', 'Annuler', '取消')),
              ),
          ],
        ),
      ] else if (models.isEmpty) ...[
        const SizedBox(height: 8),
        Text(
          context.tr(
            'Import a GGUF model. Include its mmproj file for vision, or all shards if the model is split. Tarkh copies the files into its library.',
            'Importez un modèle GGUF. Sélectionnez aussi son fichier mmproj pour la vision, ou toutes les parties s’il est fractionné. Les fichiers sont copiés dans Tarkh.',
            '导入 GGUF 模型。如需视觉功能，请一并选择对应的 mmproj 文件；分片模型需选择全部分片。Tarkh 会将文件复制到模型库。',
          ),
        ),
      ],
      for (final file in models)
        _modelTile(
          file,
          busy,
          active?.id == file.id &&
              (_vm.isLoading ||
                  _vm.connectionState == EngineConnectionState.connected),
        ),
      if (projectors.isNotEmpty)
        ExpansionTile(
          title: Text(
            context.tr(
              'Vision projectors (${projectors.length})',
              'Projecteurs de vision (${projectors.length})',
              '视觉投影器（${projectors.length}）',
            ),
          ),
          children: [
            for (final file in projectors)
              ListTile(
                leading: const Icon(Icons.visibility_outlined),
                title: Text(file.name),
                subtitle: Text(file.sizeLabel(_vm.settings.language)),
                trailing: IconButton(
                  tooltip: context.tr(
                    'Remove this projector',
                    'Retirer ce projecteur',
                    '移除此投影器',
                  ),
                  onPressed: busy ? null : () => _delete(file),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
          ],
        ),
      const SizedBox(height: 8),
      _calibrationPanel(context, busy),
      const SizedBox(height: 8),
      _memoryPanel(context),
      ExpansionTile(
        title: Text(
          context.tr('Load settings', 'Paramètres de chargement', '加载设置'),
        ),
        subtitle: Text(
          context.tr(
            'Apply on the next load',
            'Appliqués au prochain chargement',
            '下次加载时生效',
          ),
        ),
        children: [
          SwitchListTile(
            title: Text(
              context.tr(
                'Simultaneous Hybrid CPU + Vulkan GPU',
                'Mode hybride simultané CPU + GPU Vulkan',
                'CPU 与 Vulkan GPU 协同计算',
              ),
            ),
            subtitle: Text(
              context.tr(
                'Zero-penalty HOST_CACHED UMA: keeps ~20 tok/s CPU decode while running CPU + Adreno/Vulkan GPU in parallel during prefill (+37%).',
                'HOST_CACHED sans perte : garde le décodage CPU (~20 tok/s) et exécute CPU + GPU Vulkan en simultané pendant le prefill (+37 %).',
                '零额外开销的 HOST_CACHED 统一内存：解码保持约 20 词元/秒，预填充时 CPU 与 Adreno/Vulkan GPU 并行工作（提升 37%）。',
              ),
            ),
            value: _vm.settings.useGpuPrefill,
            onChanged: busy
                ? null
                : (value) => _vm.updateSettings(
                    _vm.settings.copyWith(useGpuPrefill: value),
                  ),
          ),
          SwitchListTile(
            title: Text(
              context.tr(
                'Long-Context Turbo (128k ~10 tok/s · Approximate)',
                'Turbo Long-Contexte (128k ~10 tok/s · Approximatif)',
                '长上下文加速（128k 约 10 词元/秒 · 近似计算）',
              ),
            ),
            subtitle: Text(
              context.tr(
                'Opt-in sparse mode for 32k–128k: Quest 4k exact bounding-box retrieval + Cold Q4_0 KV (-47% spill) + Dynamic MoE skip (K≥4). Leave OFF for 100% exact dense attention.',
                'Mode sparse optionnel pour 32k–128k : Quest 4k (bounding-box exact) + KV Q4_0 froid (-47 % spill) + MoE skip dynamique (K≥4). Laisser désactivé pour une attention dense 100 % exacte.',
                '可选的 32k–128k 稀疏模式：Quest 4k 精确包围盒检索 + 冷数据 Q4_0 KV（溢写减少 47%）+ 动态 MoE 跳过（K≥4）。关闭时采用完全精确的稠密注意力。',
              ),
            ),
            value: _vm.settings.longContextTurbo,
            onChanged: busy
                ? null
                : (value) => _vm.updateSettings(
                    _vm.settings.copyWith(longContextTurbo: value),
                  ),
          ),
          ListTile(
            title: Text(
              context.tr('Context window', 'Fenêtre de contexte', '上下文窗口'),
            ),
            subtitle: Text(
              context.tr(
                'Up to 128k via paged UFS NAND spill beyond hot RAM.',
                'Jusqu’à 128k grâce au débordement paginé sur stockage UFS.',
                '超出热数据内存的部分分页溢写到 UFS NAND，最高支持 128k。',
              ),
            ),
            trailing: DropdownButton<int>(
              value:
                  const [
                    512,
                    1024,
                    2048,
                    4096,
                    8192,
                    12288,
                    16384,
                    32768,
                    33792,
                    65536,
                    131072,
                  ].contains(_vm.settings.contextSize)
                  ? _vm.settings.contextSize
                  : 4096,
              items:
                  const [
                        512,
                        1024,
                        2048,
                        4096,
                        8192,
                        12288,
                        16384,
                        32768,
                        33792,
                        65536,
                        131072,
                      ]
                      .map(
                        (size) => DropdownMenuItem(
                          value: size,
                          child: Text(
                            size == 131072 ? '128k (131072)' : '$size',
                          ),
                        ),
                      )
                      .toList(),
              onChanged: busy
                  ? null
                  : (value) {
                      if (value != null) {
                        _vm.updateSettings(
                          _vm.settings.copyWith(contextSize: value),
                        );
                      }
                    },
            ),
          ),
          _threadSetting(
            context,
            title: context.tr('Decode threads', 'Threads de décodage', '解码线程数'),
            current: _vm.settings.threads,
            busy: busy,
            update: (value) => _vm.settings.copyWith(threads: value),
          ),
          _threadSetting(
            context,
            title: context.tr(
              'Prefill threads',
              'Threads de préremplissage',
              '预填充线程数',
            ),
            current: _vm.settings.prefillThreads,
            busy: busy,
            automatic: true,
            update: (value) => _vm.settings.copyWith(prefillThreads: value),
          ),
          ListTile(
            title: Text(
              context.tr('KV cache format', 'Format du cache KV', 'KV 缓存格式'),
            ),
            subtitle: Text(
              context.tr(
                'Q8 saves memory. Q4 uses a smaller cache.',
                'Q8 économise la mémoire. Q4 réduit encore le cache.',
                'Q8 节省内存，Q4 使用更小的缓存。',
              ),
            ),
            trailing: DropdownButton<KvCacheFormat>(
              value: _vm.settings.kvCacheFormat,
              items: const [
                DropdownMenuItem(value: KvCacheFormat.f16, child: Text('FP16')),
                DropdownMenuItem(value: KvCacheFormat.q8, child: Text('Q8')),
                DropdownMenuItem(value: KvCacheFormat.q4, child: Text('Q4')),
              ],
              onChanged: busy
                  ? null
                  : (value) {
                      if (value != null) {
                        _vm.updateSettings(
                          _vm.settings.copyWith(kvCacheFormat: value),
                        );
                      }
                    },
            ),
          ),
        ],
      ),
    ];
  }

  Widget _threadSetting(
    BuildContext context, {
    required String title,
    required int current,
    required bool busy,
    required ChatSettings Function(int) update,
    bool automatic = false,
  }) => ListTile(
    title: Text(title),
    trailing: DropdownButton<int>(
      value: current,
      items: [
        if (automatic)
          DropdownMenuItem(
            value: 0,
            child: Text(context.tr('Auto', 'Auto', '自动')),
          ),
        for (var threads = 1; threads <= 16; threads++)
          DropdownMenuItem(value: threads, child: Text('$threads')),
      ],
      onChanged: busy
          ? null
          : (value) {
              if (value != null) _vm.updateSettings(update(value));
            },
    ),
  );

  Widget _calibrationPanel(BuildContext context, bool busy) {
    final cal = _vm.calibration;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.tune_rounded, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      'Device auto-calibration',
                      'Calibrage automatique de l’appareil',
                      '设备自动校准',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (_vm.isCalibrating)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  FilledButton.tonal(
                    onPressed: busy ? null : _vm.runCalibration,
                    child: Text(context.tr('Calibrate', 'Calibrer', '校准')),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (cal == null)
              Text(
                context.tr(
                  'Benchmarks this phone’s DRAM bandwidth, fast CPU cluster, and Vulkan GPU (Samsung, Huawei, Pixel, Xiaomi, Nokia…).',
                  'Mesure la bande passante DRAM, les cœurs rapides et le GPU Vulkan de ce téléphone (Samsung, Huawei, Pixel, Xiaomi, Nokia…).',
                  '测试本机的 DRAM 带宽、高性能 CPU 核心及 Vulkan GPU（三星、华为、Pixel、小米、诺基亚等）。',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else ...[
              Text(
                context.tr(
                  'CPU: ${cal.bestThreads}/${cal.totalCpus} optimal threads (${cal.peakCpuGbs.toStringAsFixed(1)} GB/s DRAM)\n'
                      'GPU: ${cal.gpuName} (${cal.gpuUma ? "Vulkan UMA ${cal.gpuB32Speedup.toStringAsFixed(2)}× B=32" : "CPU-only"})\n'
                      'RAM: ${(cal.memAvailMib / 1024).toStringAsFixed(1)} / ${(cal.memTotalMib / 1024).toStringAsFixed(1)} GiB · Recommended ctx: ${cal.recommendCtx}',
                  'CPU : ${cal.bestThreads}/${cal.totalCpus} threads optimaux (${cal.peakCpuGbs.toStringAsFixed(1)} Go/s DRAM)\n'
                      'GPU : ${cal.gpuName} (${cal.gpuUma ? "Vulkan UMA ${cal.gpuB32Speedup.toStringAsFixed(2)}× B=32" : "CPU seul"})\n'
                      'RAM : ${(cal.memAvailMib / 1024).toStringAsFixed(1)} / ${(cal.memTotalMib / 1024).toStringAsFixed(1)} Gio · Contexte conseillé : ${cal.recommendCtx}',
                  'CPU：${cal.bestThreads}/${cal.totalCpus} 个最佳线程（DRAM ${cal.peakCpuGbs.toStringAsFixed(1)} GB/s）\nGPU：${cal.gpuName}（${cal.gpuUma ? "Vulkan UMA ${cal.gpuB32Speedup.toStringAsFixed(2)}× B=32" : "仅 CPU"}）\n内存：${(cal.memAvailMib / 1024).toStringAsFixed(1)} / ${(cal.memTotalMib / 1024).toStringAsFixed(1)} GiB · 建议上下文：${cal.recommendCtx}',
                ),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () {
                            _vm.applyCalibration(cal);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.tr(
                                    'Optimal settings applied (reload model to activate)',
                                    'Réglages optimaux appliqués (rechargez le modèle)',
                                    '已应用最佳设置（重新加载模型后生效）',
                                  ),
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      context.tr(
                        'Apply optimal profile',
                        'Appliquer le profil optimal',
                        '应用最佳配置',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _memoryPanel(BuildContext context) {
    final memory = _vm.memory;
    String size(int bytes) => context.tr(
      '${(bytes / 1073741824).toStringAsFixed(2)} GiB',
      '${(bytes / 1073741824).toStringAsFixed(2)} Gio',
      '${(bytes / 1073741824).toStringAsFixed(2)} GiB',
    );
    final available = memory != null ? size(memory.available) : '—';
    final total = memory != null ? size(memory.total) : '—';
    final model = memory?.model;
    final usage = model == null ? '—' : size(model);
    final kind = memory?.kind?.toUpperCase();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr('Phone memory', 'Mémoire du téléphone', '手机内存'),
              ),
              subtitle: Text(
                context.tr(
                  '$available available of $total',
                  '$available disponibles sur $total',
                  '共 $total，可用 $available',
                ),
              ),
              trailing: IconButton(
                tooltip: context.tr(
                  'Refresh memory',
                  'Actualiser la mémoire',
                  '刷新内存状态',
                ),
                onPressed: _vm.refreshMemory,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ),
            if (_vm.localModel != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  context.tr(
                    'Model process: $usage${kind != null ? ' ($kind)' : ''}',
                    'Processus du modèle : $usage${kind != null ? ' ($kind)' : ''}',
                    '模型进程：$usage${kind != null ? ' ($kind)' : ''}',
                  ),
                ),
              ),
            if (memory?.optimized == true)
              Text(
                context.tr(
                  'Optimized ARM engine',
                  'Moteur ARM optimisé',
                  '已优化的 ARM 引擎',
                ),
              ),
            if ((memory?.thermalStatus ?? 0) >= 2)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  memory!.thermalStatus >= 3
                      ? context.tr(
                          'Thermal throttling: severe heat detected',
                          'Bridé thermiquement : forte chauffe détectée',
                          '温控降频：检测到严重发热',
                        )
                      : context.tr(
                          'Phone is warm: speed may decrease',
                          'Téléphone chaud : le débit peut baisser',
                          '手机温度较高，速度可能下降',
                        ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (memory != null && memory.cacheLimit > 0) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  context.tr(
                    'Keep chat cache',
                    'Conserver le cache du chat',
                    '保留对话缓存',
                  ),
                ),
                subtitle: Text(
                  context.tr(
                    '${memory.cacheBytes ~/ 1048576} of ${memory.cacheLimit ~/ 1048576} MiB on this device',
                    '${memory.cacheBytes ~/ 1048576} sur ${memory.cacheLimit ~/ 1048576} Mio sur cet appareil',
                    '本机已使用 ${memory.cacheBytes ~/ 1048576} / ${memory.cacheLimit ~/ 1048576} MiB',
                  ),
                ),
                value: _vm.settings.persistContext,
                onChanged: _vm.purgingContext
                    ? null
                    : (value) => _vm.updateSettings(
                        _vm.settings.copyWith(persistContext: value),
                      ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _vm.canPurgeContext ? _vm.purgeContextCache : null,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(
                    context.tr(
                      'Clear chat cache',
                      'Purger le cache du chat',
                      '清除对话缓存',
                    ),
                  ),
                ),
              ),
            ],
            if (_vm.isLoading || _vm.usbSession != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _vm.unloadModel,
                  icon: const Icon(Icons.memory_outlined),
                  label: Text(
                    context.tr(
                      'Free model memory',
                      'Libérer la RAM du modèle',
                      '释放模型内存',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _modelTile(LocalModel file, bool busy, bool active) => ListTile(
    selected: active,
    leading: Icon(active ? Icons.memory_rounded : Icons.memory_outlined),
    title: Text(file.name),
    subtitle: Text(
      file.parts > 1
          ? context.tr(
              '${file.sizeLabel(_vm.settings.language)} · ${file.parts} shards',
              '${file.sizeLabel(_vm.settings.language)} · ${file.parts} parties',
              '${file.sizeLabel(_vm.settings.language)} · ${file.parts} 个分片',
            )
          : file.sizeLabel(_vm.settings.language),
    ),
    onTap: busy || active ? null : () => _vm.loadModel(file),
    trailing: PopupMenuButton<String>(
      tooltip: context.tr('Model options', 'Options du modèle', '模型选项'),
      enabled: !busy,
      onSelected: (action) {
        if (action == 'vision') {
          _chooseProjector(file);
        } else {
          _delete(file);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'vision',
          child: Text(
            context.tr(
              'Load with a projector…',
              'Charger avec un projecteur…',
              '选择投影器加载…',
            ),
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          enabled: !active,
          child: Text(
            context.tr('Remove the copy', 'Retirer la copie', '移除副本'),
          ),
        ),
      ],
    ),
  );

  List<Widget> _serverSection(BuildContext context) {
    final modelIds = _vm.remoteModels.map((model) => model.id).toList();
    final selected = _model.text.trim();
    return [
      TextField(
        controller: _endpoint,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: context.tr(
            'OpenAI API address',
            'Adresse de l’API OpenAI',
            'OpenAI API 地址',
          ),
        ),
        onSubmitted: (_) => _connect(),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _key,
        obscureText: true,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: context.tr('API key', 'Clé API', 'API 密钥'),
          helperText: context.tr(
            'Required for addresses outside loopback',
            'Obligatoire hors de la boucle locale',
            '非本机回环地址必须填写',
          ),
        ),
        onSubmitted: (_) => _connect(),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _model,
        decoration: InputDecoration(
          labelText: context.tr('Model ID', 'Identifiant du modèle', '模型 ID'),
          hintText: context.tr(
            'Automatic when empty',
            'Automatique si vide',
            '留空时自动选择',
          ),
        ),
        onSubmitted: (_) => _connect(),
      ),
      if (modelIds.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: DropdownButtonFormField<String>(
            key: ValueKey(selected),
            initialValue: modelIds.contains(selected) ? selected : '',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr(
                'Models available on the server',
                'Modèles proposés par le serveur',
                '服务器可用模型',
              ),
            ),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(
                  context.tr(
                    'Select automatically',
                    'Sélection automatique',
                    '自动选择',
                  ),
                ),
              ),
              for (final id in modelIds)
                DropdownMenuItem(
                  value: id,
                  child: Text(id, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) {
              if (id == null) return;
              _model.text = id;
              _connect(model: id);
            },
          ),
        ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed:
            _vm.connectionState == EngineConnectionState.checking ||
                _vm.isBenchmarking
            ? null
            : _connect,
        icon: const Icon(Icons.link_rounded),
        label: Text(
          context.tr('Connect to server', 'Connecter le serveur', '连接服务器'),
        ),
      ),
      if (_vm.connectionState == EngineConnectionState.connected)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.check_circle_outline),
          title: Text(_vm.announcedModel),
          subtitle: Text(
            _vm.supportsVision == true
                ? context.tr('Vision enabled', 'Vision active', '已启用视觉')
                : context.tr('Server connected', 'Serveur connecté', '服务器已连接'),
          ),
          trailing: IconButton(
            tooltip: context.tr('Copy address', 'Copier l’adresse', '复制地址'),
            icon: const Icon(Icons.copy_outlined),
            onPressed: () => Clipboard.setData(
              ClipboardData(text: _vm.policy.openaiBaseUrl),
            ),
          ),
        ),
    ];
  }
}
