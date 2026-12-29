import '../app_feature.dart';
import 'user_manual_dialog.dart' show GuideLine;

/// Android 版用户手册
///
/// 原则（2026-11-17 用户要求）：**只说明本应用有什么、怎么用** ——
/// 不写平台对比（如「Android 没有…」「桌面版才有…」）、不写技术术语
/// （SAF / 私有目录 / 通道）、不写跨版本购买指引。按运行期能力
/// （full / piano / vocal / lite）只陈述本版本的事实。
List<({String title, List<GuideLine> lines})> androidManualSections() {
  final variant = kAudioVariant;
  final sections = <({String title, List<GuideLine> lines})>[
    _start(),
    _mainScreen(),
    _displayMode(),
    // 第 4 节：阅读与浏览（2026-11-26，A04「补 1 节」口径）——
    // 翻页条 / 左右滑、A− / A+、底部上一首 / 下一首；音频形态同样适用
    _reading(),
  ];
  if (variant != AudioVariant.lite) {
    sections.add(_playback());
  }
  sections.addAll([
    _audioInfo(variant),
    _listPanel(),
    _settings(),
    _dataImport(),
    _faq(variant),
  ]);
  return sections;
}

({String title, List<GuideLine> lines}) _start() => (
      title: '打开与关闭手册',
      lines: [
        const GuideLine('打开：顶栏右侧「⋮」→「用户手册」。'),
        const GuideLine('关闭：点右上角「←」，或按系统返回键。'),
        const GuideLine('页面底部「启动时显示本手册」开关，控制每次启动是否自动打开。'),
        const GuideLine('手册最底部「关于」：显示本应用版本号、当前音频形态与数据来源致谢。'),
      ],
    );

({String title, List<GuideLine> lines}) _mainScreen() => (
      title: '主界面',
      lines: [
        const GuideLine('左上角「☰」：打开诗歌列表、分类、我的歌单。'),
        const GuideLine('中间标题：当前诗歌，如「1 颂赞独一真神」（编号 + 歌名）。'),
        const GuideLine('右上角「🔍」：搜索；「⋮」：诗歌源考、设置、用户手册。'),
        const GuideLine('标题下方按钮：左边是音频，右边是显示模式（歌词 / 简谱 / 五线谱）。'),
      ],
    );

({String title, List<GuideLine> lines}) _displayMode() => (
      title: '歌词、简谱、五线谱与和弦',
      lines: [
        const GuideLine('点「歌词 / 简谱 / 五线谱 / 和弦」切换内容（「和弦」在该首有和弦谱时出现）。'),
        const GuideLine('歌词：一页一节，顶部「＜ 第 N / M 节 ＞」翻页；翻页方式为「手动」时，在歌词上左右滑动也能翻页（只换小节，不换诗歌）。'),
        const GuideLine('点播放条最右侧「自动」后，歌词会随播放进度自动翻页（翻页时刻与每一节唱完对齐，前奏与节间停顿期间不翻页）。'),
        const GuideLine('简谱、五线谱：显示该首的谱面图片；双指捏合缩放，单指拖动，双击复位。'),
        const GuideLine('和弦：和弦标记 + 简谱数字 + 歌词的图片（两页的诗歌已拼成一张）；同样可缩放拖动、双击复位。'),
      ],
    );

/// 阅读与浏览（A04「补 1 节」）：只讲有什么 / 怎么用 —— 不写平台对比、
/// 不写技术术语；音频形态同样适用（翻页条 / 字号 / 上一首·下一首 都存在）。
({String title, List<GuideLine> lines}) _reading() => (
      title: '阅读与浏览',
      lines: [
        const GuideLine('顶部「＜ 第 N / M 节 ＞」翻页；「手动」翻页时在歌词上左右滑动也可切换小节。'),
        const GuideLine('顶部右侧「A− / A+」调歌词字号，共 6 档：80% / 100% / 125% / 150% / 175% / 200%（设置自动记住）。'),
        const GuideLine('底部「上一首 / 下一首」切换诗歌。'),
      ],
    );

({String title, List<GuideLine> lines}) _playback() => (
      title: '播放',
      lines: [
        const GuideLine('底部播放条：拖进度条可跳转；按钮为上一首、播放 / 暂停、下一首；最右侧「自动 / 手动」切换翻页方式。'),
        const GuideLine('音量请用手机音量键调节。'),
        const GuideLine('播放时可在通知栏和锁屏上控制播放、暂停、上一首、下一首。'),
        const GuideLine('蓝牙耳机 / 蓝牙音箱断开连接时自动暂停播放（重新连接后点播放键继续）。'),
        const GuideLine('蓝牙耳机 / 蓝牙音箱上的控制键（播放·暂停 / 上一首 / 下一首）可控制本应用。'),
      ],
    );

({String title, List<GuideLine> lines}) _audioInfo(AudioVariant variant) {
  switch (variant) {
    case AudioVariant.full:
      return (
        title: '音频选择',
        lines: [
          const GuideLine('点左侧音频按钮，可在「钢琴」和「人声」之间切换。'),
          const GuideLine('若该首只有一种音频，点击时会提示「该首只有…音频」。'),
        ],
      );
    case AudioVariant.piano:
      return (
        title: '音频',
        lines: [
          const GuideLine('本应用提供钢琴伴奏音频。'),
        ],
      );
    case AudioVariant.vocal:
      return (
        title: '音频',
        lines: [
          const GuideLine('本应用提供人声演唱音频。'),
        ],
      );
    case AudioVariant.lite:
      return (
        title: '音频',
        lines: [
          const GuideLine('本应用没有播放功能，只提供歌词与谱面阅读。'),
          const GuideLine('页面底部可点「上一首」「下一首」切换诗歌；最右侧「自动 / 手动」切换翻页方式。'),
        ],
      );
  }
}

({String title, List<GuideLine> lines}) _listPanel() => (
      title: '诗歌列表与歌单',
      lines: [
        const GuideLine('「诗歌列表」：全部 474 首，按编号排列。'),
        const GuideLine('「分类」：按主题分组浏览。'),
        const GuideLine('「我的歌单」：新建、改名、删除歌单，并可把诗歌加入歌单。'),
        const GuideLine('新建或修改歌单时的搜索框：输入编号、歌名或歌词都能搜到，点「添加」加入歌单。'),
        const GuideLine('查看歌单时：长按诗歌名称 5 秒进入排序状态，按住右侧「☰」按钮可上下拖动调整顺序（自动保存）；超过一页（35 首）的歌单不支持排序，会弹窗提示。'),
        const GuideLine('列表顶部搜索框：输入编号可定位该首，输入歌名或歌词可筛选。'),
        const GuideLine('点诗歌即开始浏览或播放；选择后列表自动收起。'),
      ],
    );

({String title, List<GuideLine> lines}) _settings() => (
      title: '设置',
      lines: [
        const GuideLine('进入：顶栏「⋮」→「设置」。'),
        const GuideLine('配色：晨光蓝、暖阳金、静谧绿、典雅紫、暗夜墨，点选立即生效。'),
        const GuideLine('字号：标准 / 大 / 特大，点选立即生效。'),
        const GuideLine('深色下谱面显示：暗化、原色、反色三选一（仅深色配色下生效）。'),
        if (kHasAudio)
          const GuideLine('默认音频版本：鋼琴版 / 人聲版，点选即作为默认播放版本。'),
        if (kHasAudio)
          const GuideLine('自动播放：开关（默认打开）。打开时切换诗歌、切换音频版本、搜索命中、本首播放完都会自动开始播放；关闭后这些情况都不会自动播放，需要点播放键才出声。'),
        if (kHasAudio)
          const GuideLine('屏幕常亮：歌词模式 + 翻页为「自动」+ 正在播放时屏幕保持常亮；其它情况按系统设置息屏。'),
        const GuideLine('数据导入：选择扫描图 / 人声 / 钢琴 / 和弦谱的压缩包，程序自动识别类型并导入（见下一节）。'),
        const GuideLine('素材自检：点一次后请等待转圈结束，结果按类型分条列出「完整版应有 / 现有 / 缺失 / 损坏」与状态结论。'),
      ],
    );

({String title, List<GuideLine> lines}) _dataImport() => (
      title: '数据导入',
      lines: [
        const GuideLine('安装包附带四类压缩文件：扫描图、人声、钢琴、和弦谱。'),
        const GuideLine('导入步骤：设置 →「数据导入」→ 选择压缩文件（可一次选多个）→ 等待进度完成。程序会自动识别类型，只需选文件，不用先选类型。'),
        const GuideLine('程序只取需要的文件，同名文件直接覆盖；导入完成后界面自动更新。'),
        const GuideLine('导入后可点「素材自检」，按类型查看是否有缺失或损坏的文件。'),
      ],
    );

({String title, List<GuideLine> lines}) _faq(AudioVariant variant) => (
      title: '常见问题',
      lines: [
        if (variant != AudioVariant.lite)
          const GuideLine('播放没有声音：该首没有音频文件，导入对应的音频包即可。'),
        const GuideLine('简谱或五线谱显示「暂无」：该首没有谱面图片，导入扫描图包即可。'),
        if (variant != AudioVariant.lite)
          const GuideLine('个别诗歌只有合唱或鋼琴音源，播放时仍按所选类型（人声 / 钢琴）显示。'),
        const GuideLine('导入完成但内容没变：稍等片刻界面会自动更新；若仍无变化，重启应用即可。'),
        const GuideLine('自检提示缺失或损坏：重新导入对应的数据包。'),
        if (variant == AudioVariant.full)
          const GuideLine('音频按钮点了没反应：该首只有一种音频，程序会给出提示。'),
      ],
    );
