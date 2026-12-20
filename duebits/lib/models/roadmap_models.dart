class RoadmapTask {
  final String id;
  final String title;
  final String desc;
  final String tag;
  final String tagClass;

  const RoadmapTask({
    required this.id,
    required this.title,
    required this.desc,
    required this.tag,
    required this.tagClass,
  });
}

class TaskSection {
  final String heading;
  final List<RoadmapTask> tasks;

  const TaskSection({
    required this.heading,
    required this.tasks,
  });
}

class Week {
  final String id;
  final String icon;
  final String title;
  final String desc;
  final String badge;
  final bool defaultOpen;
  final List<TaskSection> sections;

  const Week({
    required this.id,
    required this.icon,
    required this.title,
    required this.desc,
    required this.badge,
    this.defaultOpen = false,
    required this.sections,
  });
}

class Phase {
  final String id;
  final String number;
  final String headline;
  final String byline;
  final List<Week> weeks;

  const Phase({
    required this.id,
    required this.number,
    required this.headline,
    required this.byline,
    required this.weeks,
  });
}
