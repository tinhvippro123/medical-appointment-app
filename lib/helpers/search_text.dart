String normalizeSearchText(String value) {
  var result = value.toLowerCase().replaceAll('\n', ' ').replaceAll('đ', 'd');
  const groups = [
    'àáạảãâầấậẩẫăằắặẳẵ',
    'èéẹẻẽêềếệểễ',
    'ìíịỉĩ',
    'òóọỏõôồốộổỗơờớợởỡ',
    'ùúụủũưừứựửữ',
    'ỳýỵỷỹ',
  ];
  const replacements = ['a', 'e', 'i', 'o', 'u', 'y'];
  for (var i = 0; i < groups.length; i++) {
    for (final character in groups[i].split('')) {
      result = result.replaceAll(character, replacements[i]);
    }
  }
  return result;
}
