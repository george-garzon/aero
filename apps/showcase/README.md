# Aero showcase

Every shipped Aero component, a style playground, and the travel dashboard screen.
The same app, compiled for the web, provides the docs site's live previews.

```bash
flutter run                      # device of your choice
flutter run -d chrome            # web
```

Embed contract used by the docs: `?demo=<id>&theme=light|dark&preset=minimal|native&platform=ios|android&embed=1`.
Demo ids are listed in `lib/demos/demos.dart`. Each demo file is shown verbatim in the docs.

All data is fictional; the map is painted locally (no tiles, no API key).
