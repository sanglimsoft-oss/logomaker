import 'package:logomaker_core/logomaker_core.dart';

import '../fonts/font_book.dart';
import '../render/text_layout.dart';
import 'shapes_library.dart';

const templateCategories = {
  'cafe': ('Cafe', '카페'),
  'bakery': ('Bakery', '베이커리'),
  'food': ('Restaurant', '음식점'),
  'beauty': ('Beauty', '뷰티'),
  'fitness': ('Fitness', '운동'),
  'tech': ('Tech', '기술'),
  'education': ('Education', '교육'),
  'pet': ('Pets', '반려동물'),
  'flower': ('Flowers', '꽃'),
  'music': ('Music', '음악'),
  'photo': ('Photo', '사진'),
  'travel': ('Travel', '여행'),
  'build': ('Construction', '건축·시공'),
  'clean': ('Cleaning', '청소'),
  'health': ('Health', '건강'),
  'fashion': ('Fashion', '패션'),
  'legal': ('Law & finance', '법률·금융'),
  'sports': ('Sports', '스포츠'),
  'farm': ('Farm', '농장'),
  'art': ('Art studio', '공방·미술'),
};

/// Sample words, icons, a two color palette and a serif or script mood.
typedef _Trade = ({
  List<String> en,
  List<String> ko,
  List<String> icons,
  int ink,
  int accent,
  int paper,
});

_Trade _t(
  List<String> en,
  List<String> ko,
  List<String> icons,
  int ink,
  int accent,
  int paper,
) => (en: en, ko: ko, icons: icons, ink: ink, accent: accent, paper: paper);

// en/ko: name, tagline.
final Map<String, _Trade> _trades = {
  'cafe': _t(
    ['CORNER CUP', 'COFFEE ROASTERS'],
    ['모퉁이 커피', '직접 볶는 원두'],
    ['cup', 'leaf-pair', 'sunrise'],
    0xFF3B2A20,
    0xFFB5793D,
    0xFFF5EFE6,
  ),
  'bakery': _t(
    ['WARM LOAF', 'DAILY BAKERY'],
    ['아침 빵집', '매일 굽는 빵'],
    ['bread', 'cupcake', 'sun'],
    0xFF4A2E1F,
    0xFFC4682D,
    0xFFFBF3E7,
  ),
  'food': _t(
    ['OPEN TABLE', 'HOME KITCHEN'],
    ['집밥 한상', '정성 가득 한 끼'],
    ['fork-knife', 'flame', 'fish'],
    0xFF2B2B2B,
    0xFFA8321F,
    0xFFF7F2EC,
  ),
  'beauty': _t(
    ['SOFT LINE', 'HAIR STUDIO'],
    ['고운 결', '헤어 스튜디오'],
    ['scissors', 'comb', 'sparkle'],
    0xFF2E2633,
    0xFF9A6A7A,
    0xFFF6F0F2,
  ),
  'fitness': _t(
    ['IRON DAY', 'TRAINING CLUB'],
    ['단단 체육관', '트레이닝 센터'],
    ['dumbbell', 'bolt', 'pulse'],
    0xFF151515,
    0xFFD24A1F,
    0xFFF1F1EF,
  ),
  'tech': _t(
    ['NODE WORKS', 'SOFTWARE LAB'],
    ['마디 연구소', '소프트웨어 개발'],
    ['chip', 'code', 'polygon6-ring'],
    0xFF10243E,
    0xFF1F7A8C,
    0xFFEEF3F6,
  ),
  'education': _t(
    ['BRIGHT STEP', 'LEARNING CENTER'],
    ['한걸음 학원', '배움의 시작'],
    ['book', 'cap', 'bulb'],
    0xFF1D2D50,
    0xFFC28B21,
    0xFFF6F4EE,
  ),
  'pet': _t(
    ['HAPPY PAW', 'PET CARE'],
    ['산책 친구', '반려동물 돌봄'],
    ['paw', 'heart', 'house'],
    0xFF33302B,
    0xFF5E8C6A,
    0xFFF4F1EA,
  ),
  'flower': _t(
    ['FIELD BLOOM', 'FLOWER SHOP'],
    ['들꽃 정원', '꽃집'],
    ['flower8', 'petal6', 'leaf-pair'],
    0xFF2F3E2E,
    0xFFB4586B,
    0xFFFAF4F1,
  ),
  'music': _t(
    ['LOW TIDE', 'SOUND STUDIO'],
    ['울림 스튜디오', '음악 작업실'],
    ['note', 'headphones', 'mic'],
    0xFF1B1B2F,
    0xFF7A5AA6,
    0xFFF2F0F6,
  ),
  'photo': _t(
    ['STILL LIGHT', 'PHOTOGRAPHY'],
    ['빛 사진관', '기억을 담다'],
    ['camera', 'polygon8-thin', 'sun'],
    0xFF222222,
    0xFF8A7356,
    0xFFF4F3F0,
  ),
  'travel': _t(
    ['FAR ROAD', 'TRAVEL CO.'],
    ['먼 길 여행', '함께 떠나요'],
    ['plane', 'compass', 'mountain'],
    0xFF133B4F,
    0xFFD07A2D,
    0xFFF0F5F7,
  ),
  'build': _t(
    ['STONE GATE', 'CONSTRUCTION'],
    ['바른 건설', '설계와 시공'],
    ['house', 'building', 'hammer'],
    0xFF26282B,
    0xFFC98A14,
    0xFFF3F2EF,
  ),
  'clean': _t(
    ['CLEAR ROOM', 'CLEANING SERVICE'],
    ['말끔 청소', '홈 클리닝'],
    ['sparkle', 'broom', 'drop'],
    0xFF17414F,
    0xFF2E8FA3,
    0xFFEFF7F8,
  ),
  'health': _t(
    ['CALM CARE', 'WELLNESS CLINIC'],
    ['온 건강', '몸과 마음'],
    ['health', 'pulse', 'leaf'],
    0xFF1F3A35,
    0xFF3D8B73,
    0xFFF0F6F3,
  ),
  'fashion': _t(
    ['PLAIN THREAD', 'APPAREL'],
    ['실 한 올', '의류 편집숍'],
    ['hanger', 'gem-line', 'shirt'],
    0xFF191919,
    0xFF8C6F5A,
    0xFFF5F2EF,
  ),
  'legal': _t(
    ['TRUE NORTH', 'LAW & ADVISORY'],
    ['바른 길', '법률·세무 상담'],
    ['scale', 'column', 'shield-ring'],
    0xFF14213D,
    0xFF8D6F2E,
    0xFFF4F2EC,
  ),
  'sports': _t(
    ['FAST LANE', 'SPORTS CLUB'],
    ['달림 클럽', '생활 체육'],
    ['ball', 'star5-mid', 'shield-point'],
    0xFF0F2A44,
    0xFFC0362C,
    0xFFF1F3F6,
  ),
  'farm': _t(
    ['GREEN ACRE', 'FAMILY FARM'],
    ['푸른 들 농장', '산지 직송'],
    ['tree-round', 'sunrise', 'leaf-vein'],
    0xFF2C3B1F,
    0xFF9A7B28,
    0xFFF4F3E8,
  ),
  'art': _t(
    ['SMALL ROOM', 'CRAFT STUDIO'],
    ['작은 공방', '손으로 만듭니다'],
    ['palette', 'brush', 'pencil'],
    0xFF2D2A32,
    0xFFB55A3C,
    0xFFF7F3EE,
  ),
};

const _layoutNames = [
  ('Stacked', '세로형'),
  ('Side', '가로형'),
  ('Badge', '원형 배지'),
  ('Frame', '테두리'),
  ('Band', '색 띠'),
  ('Minimal', '미니멀'),
];

const _latinPairs = [
  ('BebasNeue-Regular', 'Lato-Regular'),
  ('ArchivoBlack-Regular', 'Barlow-Medium'),
  ('DMSerifDisplay-Regular', 'Poppins-Regular'),
  ('Marcellus-Regular', 'CrimsonText-Regular'),
  ('Anton-Regular', 'SpaceMono-Regular'),
  ('Poppins-Bold', 'Poppins-Regular'),
  ('Prata-Regular', 'Lato-Regular'),
  ('Staatliches-Regular', 'Barlow-Medium'),
];

const _koreanPairs = [
  ('BlackHanSans-Regular', 'NanumGothic-Regular'),
  ('DoHyeon-Regular', 'NanumGothic-Regular'),
  ('SongMyung-Regular', 'NanumMyeongjo-Regular'),
  ('NanumMyeongjo-Regular', 'NanumGothic-Regular'),
  ('Jua-Regular', 'NanumGothic-Regular'),
  ('NanumGothic-ExtraBold', 'NanumGothic-Regular'),
];

/// One template before its text is measured.
class TemplateSpec {
  TemplateSpec(this.category, this.layout, this.index);

  final String category;
  final int layout;
  final int index;

  String get id => '$category-$layout';

  (String, String) get fontsEn =>
      _latinPairs[(index + layout * 3) % _latinPairs.length];
  (String, String) get fontsKo =>
      _koreanPairs[(index + layout) % _koreanPairs.length];

  List<String> familiesFor(String language) {
    final (a, b) = language == 'ko' ? fontsKo : fontsEn;
    return [a, b];
  }

  /// Searchable listing; the design itself comes from [build].
  late final LogoTemplate listing = () {
    final trade = _trades[category]!;
    final (en, ko) = templateCategories[category]!;
    final (layoutEn, layoutKo) = _layoutNames[layout];
    return LogoTemplate(
      id: id,
      category: category,
      names: {'en': '$en · $layoutEn', 'ko': '$ko · $layoutKo'},
      tags: {
        'en': [...trade.en, en, ...trade.icons],
        'ko': [...trade.ko, ko],
      },
      document: LogoDocument(width: 1000, height: 1000),
    );
  }();

  /// Builds the design; the fonts of [familiesFor] must be loaded.
  LogoDocument build(FontBook fonts, String language) {
    final trade = _trades[category]!;
    final [name, tagline] = language == 'ko' ? trade.ko : trade.en;
    final (display, body) = language == 'ko' ? fontsKo : fontsEn;
    final icon = iconsById[trade.icons[layout % trade.icons.length]]!;
    final objects = <LogoObject>[];
    var next = 0;
    String newId() => 't${next++}';

    void shape(
      LibraryIcon source,
      double cx,
      double cy,
      double size,
      int color,
    ) {
      objects.add(
        PathObject(
          id: newId(),
          icon: source.id,
          pathData: source.path,
          width: 100,
          height: 100,
          style: Style(
            fill: color,
            transform: Matrix2x3(
              size / 100,
              0,
              0,
              size / 100,
              cx - size / 2,
              cy - size / 2,
            ),
          ),
        ),
      );
    }

    // Centers a line on (cx, cy), shrinking it to fit maxWidth.
    void line(
      String text,
      String family,
      double cx,
      double cy,
      double size,
      double maxWidth,
      int color, {
      double spacing = 0,
      bool left = false,
    }) {
      var object = makeText(
        fonts,
        id: newId(),
        text: text,
        family: family,
        size: size,
        spacing: spacing,
        style: Style(fill: color),
      );
      final k = object.width > maxWidth ? maxWidth / object.width : 1.0;
      final x = left ? cx : cx - object.width * k / 2;
      object = object.withStyle(
        object.style.copyWith(
          transform: Matrix2x3(k, 0, 0, k, x, cy - object.height * k / 2),
        ),
      ) as TextObject;
      objects.add(object);
    }

    // Places curved text so that its circle is centered on (500, 500).
    void arc(
      String text,
      String family,
      double size,
      double radius,
      int color, {
      bool below = false,
    }) {
      final object = makeText(
        fonts,
        id: newId(),
        text: text,
        family: family,
        size: size,
        spacing: size * 0.08,
        radius: radius,
        below: below,
        style: Style(fill: color),
      );
      // The circle center inside the text box goes to the canvas center.
      final center = shapeOf(fonts, object).origin;
      objects.add(
        object.withStyle(
          object.style.copyWith(
            transform: Matrix2x3.translation(500 - center.x, 500 - center.y),
          ),
        ),
      );
    }

    int? background = trade.paper;
    switch (layout) {
      case 0:
        shape(icon, 500, 330, 300, trade.accent);
        line(name, display, 500, 620, 130, 820, trade.ink);
        line(tagline, body, 500, 745, 50, 700, trade.ink, spacing: 6);
      case 1:
        shape(icon, 210, 500, 250, trade.accent);
        line(name, display, 380, 460, 105, 560, trade.ink, left: true);
        line(
          tagline,
          body,
          380,
          580,
          42,
          560,
          trade.accent,
          spacing: 4,
          left: true,
        );
      case 2:
        shape(iconsById['circle']!, 500, 500, 840, trade.ink);
        shape(iconsById['ring0']!, 500, 500, 800, trade.paper);
        shape(iconsById['ring0']!, 500, 500, 520, trade.paper);
        shape(icon, 500, 500, 290, trade.accent);
        arc(name, display, 70, 325, trade.paper);
        arc(tagline, body, 46, 325, trade.paper, below: true);
        background = null;
      case 3:
        shape(iconsById['box0']!, 500, 500, 820, trade.ink);
        shape(iconsById['box0']!, 500, 500, 776, trade.accent);
        shape(icon, 500, 350, 220, trade.ink);
        line(name, display, 500, 580, 115, 660, trade.ink);
        shape(iconsById['bar3']!, 500, 670, 160, trade.accent);
        line(tagline, body, 500, 740, 42, 600, trade.ink, spacing: 5);
      case 4:
        shape(iconsById['bar40']!, 500, 620, 1000, trade.ink);
        shape(icon, 500, 265, 270, trade.accent);
        line(name, display, 500, 585, 130, 860, trade.paper);
        line(tagline, body, 500, 715, 44, 760, trade.paper, spacing: 8);
      default:
        shape(icon, 500, 340, 170, trade.ink);
        line(name, display, 500, 540, 100, 800, trade.ink, spacing: 14);
        shape(iconsById['bar3']!, 500, 620, 120, trade.accent);
        line(tagline, body, 500, 690, 38, 660, trade.accent, spacing: 10);
        background = null;
    }
    return LogoDocument(
      width: 1000,
      height: 1000,
      background: background,
      objects: objects,
    );
  }
}

/// 20 trades in 6 layouts.
final List<TemplateSpec> templateSpecs = [
  for (var layout = 0; layout < _layoutNames.length; layout++)
    for (final (index, category) in templateCategories.keys.indexed)
      TemplateSpec(category, layout, index),
];

final Map<String, TemplateSpec> _specsById = {
  for (final spec in templateSpecs) spec.id: spec,
};

List<TemplateSpec> findTemplates(String query, {String? category}) => [
  for (final t in searchTemplates(
    templateSpecs.map((s) => s.listing),
    query,
    category: category,
  ))
    _specsById[t.id]!,
];
