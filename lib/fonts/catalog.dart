/// Bundled fonts (all SIL Open Font License); family names are file names.
const fontFamilies = [
  'Poppins-Regular', 'Poppins-Bold', 'Lato-Regular', 'Lato-Black',
  'Barlow-Medium', 'ArchivoBlack-Regular', 'Anton-Regular',
  'BebasNeue-Regular', 'FjallaOne-Regular', 'Staatliches-Regular',
  'RussoOne-Regular', 'Michroma-Regular', 'Audiowide-Regular',
  'BlackOpsOne-Regular', 'Bungee-Regular', 'Bangers-Regular',
  'ConcertOne-Regular', 'PassionOne-Regular', 'PaytoneOne-Regular',
  'TitanOne-Regular', 'LilitaOne-Regular', 'Righteous-Regular',
  'FugazOne-Regular', 'Shrikhand-Regular', 'AlfaSlabOne-Regular',
  'AbrilFatface-Regular', 'DMSerifDisplay-Regular', 'Prata-Regular',
  'Marcellus-Regular', 'Italiana-Regular', 'CrimsonText-Regular',
  'CinzelDecorative-Regular', 'PoiretOne-Regular', 'Monoton-Regular',
  'Lobster-Regular', 'Pacifico-Regular', 'GreatVibes-Regular',
  'Sacramento-Regular', 'KaushanScript-Regular', 'Courgette-Regular',
  'SpaceMono-Regular', 'VT323-Regular',
  // Korean
  'NanumGothic-Regular', 'NanumGothic-ExtraBold', 'NanumMyeongjo-Regular',
  'BlackHanSans-Regular', 'DoHyeon-Regular', 'Jua-Regular',
  'SongMyung-Regular', 'Gugi-Regular', 'NanumPenScript-Regular',
];

/// Used for characters the chosen font lacks (mostly Hangul).
const fallbackFamily = 'NanumGothic-Regular';

String fontLabel(String family) {
  final parts = family.split('-');
  final name = parts.first.replaceAllMapped(
    RegExp('(?<=[a-z])(?=[A-Z])'),
    (_) => ' ',
  );
  return parts.length < 2 || parts[1] == 'Regular' ? name : '$name ${parts[1]}';
}
