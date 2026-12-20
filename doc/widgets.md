# Widgets on the lock screen and the feed page

An application can show a small widget on the lock screen (at most two widgets, above the notifications) and on the
feed page (below the control center). The widget is QML that runs inside lipstick.

## Files

A package installs one directory per widget:

```
/usr/share/glacier-home/widgets/ID/widget.json
/usr/share/glacier-home/widgets/ID/Widget.qml
```

The directory name is the id of the widget, a short word such as `weather` or `agenda`.

`widget.json`:

```json
{
    "name": "Weather",
    "icon": "/usr/share/glacier-weather/icons/glacier-weather.svg",
    "places": ["lockscreen", "feed"],
    "privateData": false
}
```

- `name`: shown in the settings
- `icon`: shown in the settings
- `places`: `lockscreen`, `feed` or both
- `privateData`: `true` when the widget shows personal data (events, messages)

`Widget.qml` has an `Item` as its root. glacier-home sets its width; the widget sets `implicitHeight`. When the root
declares these properties, glacier-home sets them:

- `property string place`: `lockscreen` or `feed`
- `property bool showDetails`: `false` on the lock screen for a widget with `privateData`, unless the user allows
  details on the lock screen (`/home/glacier/lockScreen/showNotifiBody`, the same setting as for notifications).
  Show a summary then ("2 events today"), never the private text.

## Data rule

The widget runs in the compositor. A slow widget makes the whole screen slow.

- Read only local data that is ready: a dconf value (`Nemo.Configuration`), a cache that the application writes, or
  a model that loads in a thread (the agenda model of `org.nemomobile.calendar`).
- No network, no D-Bus calls that wait for an answer, no file reading in JavaScript.
- The application updates the cache when it has new data. The widget only shows it.

## Order and visibility

The dconf keys `/home/glacier/lockScreen/widgets` and `/home/glacier/feedsPage/widgets` hold the ids in their order.
An unset key shows every installed widget of that place, sorted by id. An empty list shows none. glacier-home reads
the widget directory when lipstick starts.

## Errors

glacier-home loads each widget asynchronously in its own `Loader`. A widget with a QML error or a missing module is
left out with a warning in the journal; the other widgets and the lock screen keep working. A widget without
`widget.json`, with a broken `widget.json` or without `Widget.qml` is left out too.

The test `tests/widget_area` loads working and broken widgets.
