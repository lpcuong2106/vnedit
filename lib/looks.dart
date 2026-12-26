enum Collection {
  essentials('Cơ bản', 'Essentials'),
  portrait('Chân dung', 'Portrait'),
  film('Film', 'Film'),
  cinema('Điện ảnh', 'Cinema'),
  travel('Du lịch', 'Travel'),
  night('Đêm phố', 'Night');

  const Collection(this.vi, this.en);
  final String vi, en;
  List<Look> get looks => Look.values
      .where((item) => item.collection == this)
      .toList(growable: false);
}

// Enum names are stable identifiers in local project files.
// Each grade maps neutral black and white to separate RGB endpoints.
// A signed channel mixer biases foliage, skies or warm hues without moving grays.
enum Look {
  original('Original', null, 'lake'),
  amber('Amber', Collection.essentials, 'dunes'),
  jade('Jade', Collection.essentials, 'forest'),
  dusk('Dusk', Collection.essentials, 'city'),
  mono('Mono', Collection.essentials, 'lake'),
  faded('Fade', Collection.essentials, 'beach'),

  petal(
    'Petal',
    Collection.portrait,
    'portrait',
    Grade([21, 10, 18], [266, 250, 252], .91, red: .04),
  ),
  silk(
    'Silk',
    Collection.portrait,
    'portrait',
    Grade([22, 24, 26], [257, 257, 252], .78),
  ),
  peach(
    'Peach',
    Collection.portrait,
    'portrait',
    Grade([10, 7, 5], [276, 254, 238], 1.04, green: .07),
  ),
  pearl(
    'Pearl',
    Collection.portrait,
    'portrait',
    Grade([5, 14, 24], [255, 263, 270], .88, red: .06),
  ),
  latte(
    'Latte',
    Collection.portrait,
    'portrait',
    Grade([15, 8, 4], [251, 231, 211], .75, green: .08),
  ),

  honey(
    'Honey',
    Collection.film,
    'dunes',
    Grade([14, 9, 12], [273, 246, 207], 1.12, green: .08),
  ),
  matcha(
    'Matcha',
    Collection.film,
    'forest',
    Grade([19, 28, 19], [246, 250, 218], .86, red: -.09, blue: .09),
  ),
  polaroid(
    'Polaroid',
    Collection.film,
    'beach',
    Grade([37, 31, 42], [254, 239, 220], .87, red: .09, blue: -.06),
  ),
  retro(
    'Retro 90',
    Collection.film,
    'lake',
    Grade([23, 10, 28], [272, 249, 222], 1.18, green: -.12, blue: .14),
  ),
  silver(
    'Silver',
    Collection.film,
    'portrait',
    Grade([24, 22, 23], [240, 235, 224], 0),
  ),

  coast(
    'Riviera',
    Collection.cinema,
    'beach',
    Grade([-14, 13, 24], [279, 245, 216], 1.12, green: .13, blue: -.08),
  ),
  juniper(
    'Pine',
    Collection.cinema,
    'forest',
    Grade([-17, 4, 10], [221, 233, 207], .79, red: -.14, green: -.04),
  ),
  slate(
    'Slate',
    Collection.cinema,
    'lake',
    Grade([-18, -9, 8], [236, 249, 255], .53, red: .08),
  ),
  mars(
    'Mars',
    Collection.cinema,
    'dunes',
    Grade([14, -13, -6], [285, 235, 196], .95, green: -.12, blue: .12),
  ),
  noir(
    'Noir',
    Collection.cinema,
    'city',
    Grade([-22, -22, -22], [279, 279, 279], 0),
  ),

  aqua(
    'Aqua',
    Collection.travel,
    'beach',
    Grade([-7, 13, 16], [256, 270, 259], 1.22, green: .15, blue: -.14),
  ),
  alpine(
    'Alpine',
    Collection.travel,
    'lake',
    Grade([-16, -8, -5], [266, 271, 281], 1.11, green: -.06, blue: .08),
  ),
  island(
    'Island',
    Collection.travel,
    'forest',
    Grade([4, 8, -9], [269, 265, 226], 1.26, red: -.13, blue: -.08),
  ),
  sunset(
    'Sunset',
    Collection.travel,
    'dunes',
    Grade([12, -4, 16], [297, 243, 202], 1.17, red: .1, green: .07),
  ),
  mist(
    'Hạ Long',
    Collection.travel,
    'lake',
    Grade([30, 40, 47], [246, 258, 260], .7, blue: -.11),
  ),

  neon(
    'Neon',
    Collection.night,
    'city',
    Grade([6, -12, 18], [290, 248, 302], 1.28, red: .18, green: -.1, blue: .15),
  ),
  cyan(
    'Cyan',
    Collection.night,
    'city',
    Grade([-12, 11, 18], [204, 277, 279], .84, green: .24, blue: -.14),
  ),
  violet(
    'Violet',
    Collection.night,
    'city',
    Grade([17, 0, 28], [272, 220, 296], .95, red: .24, blue: .08),
  ),
  tungsten(
    'Tungsten',
    Collection.night,
    'city',
    Grade([7, -3, -12], [291, 233, 173], .85, green: .16, blue: -.19),
  ),
  midnight(
    'Midnight',
    Collection.night,
    'city',
    Grade([0, 5, 19], [198, 223, 266], .31, red: .09, blue: .18),
  ),
  milky(
    'Milky',
    Collection.portrait,
    'portrait',
    Grade([34, 31, 29], [265, 258, 256], .79, red: .04),
  ),
  vandyke(
    'Vandyke',
    Collection.film,
    'dunes',
    Grade([19, 9, 4], [269, 233, 194], .49, blue: -.08),
  ),
  daylight(
    'Phone HDR',
    Collection.essentials,
    'lake',
    Grade([-4, -5, -7], [263, 265, 264], 1.08, green: .02),
  );

  const Look(this.title, this.collection, this._photo, [this.grade]);
  final String title, _photo;
  final Collection? collection;
  final Grade? grade;
  String get asset => 'assets/$_photo.jpg';
}

class Grade {
  const Grade(
    this.black,
    this.white,
    this.saturation, {
    this.red = 0,
    this.green = 0,
    this.blue = 0,
  });
  final List<int> black, white;
  final double saturation, red, green, blue;

  // Bake into the existing 4x5 filter so preview and export need one color pass.
  // Each row's chromatic offsets sum to zero, preserving the neutral endpoints.
  List<double> apply(List<double> base, double mix) {
    final split = [
      [0.0, -red, red],
      [green, 0.0, -green],
      [-blue, blue, 0.0],
    ];
    final result = List<double>.of(base);
    for (int row = 0; row < 3; row++) {
      final scale = (white[row] - black[row]) / 255;
      final offset = row * 5;
      for (int col = 0; col < 3; col++) {
        final neutral = (1 - saturation) * const [.2126, .7152, .0722][col];
        final channel =
            neutral + (row == col ? saturation : 0) + split[row][col];
        final coefficient = scale * channel;
        final delta = (coefficient - (row == col ? 1 : 0)) * mix;
        for (int i = 0; i < 5; i++) {
          result[offset + i] += delta * base[col * 5 + i];
        }
      }
      result[offset + 4] += black[row] * mix;
    }
    return result;
  }
}
