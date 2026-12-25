import 'package:material_ui/material_ui.dart';

import 'looks.dart';
import 'text.dart';

class CollectionTabs extends StatelessWidget {
  const CollectionTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final Collection selected;
  final ValueChanged<Collection> onChanged;
  @override
  Widget build(BuildContext context) => DefaultTabController(
    key: ValueKey(selected),
    length: Collection.values.length,
    initialIndex: selected.index,
    child: TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelColor: lime,
      unselectedLabelColor: muted,
      indicatorColor: lime,
      dividerColor: Colors.transparent,
      labelPadding: const EdgeInsets.symmetric(horizontal: 12),
      onTap: (index) => onChanged(Collection.values[index]),
      tabs: [
        for (final collection in Collection.values)
          Tab(text: context.tr(collection.vi, collection.en)),
      ],
    ),
  );
}
