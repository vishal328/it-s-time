// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'Alarmas que saben dónde estás';

  @override
  String get chooseLanguageTitle => 'Elige tu idioma';

  @override
  String get chooseLanguageBody =>
      'Elegimos el idioma de tu teléfono. Puedes cambiarlo cuando quieras desde el menú.';

  @override
  String get searchLanguages => 'Buscar idiomas';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get onb1Title => 'Despierta justo a tiempo';

  @override
  String get onb1Body =>
      'Crea alarmas en segundos, elige los días de repetición y pospón con un toque.';

  @override
  String get onb2Title => 'No te pases de parada';

  @override
  String get onb2Body =>
      'Elige un lugar en el mapa. Sonaremos cuando estés cerca, así puedes relajarte en el camino.';

  @override
  String get onb3Title => 'Recuerda lo importante';

  @override
  String get onb3Body =>
      'Recordatorios, notas, una brújula y un cronómetro. Todo para tu día en un solo lugar.';

  @override
  String get letsStart => 'Empecemos';

  @override
  String stepOf(int current, int total) {
    return '$current de $total';
  }

  @override
  String get skip => 'Omitir';

  @override
  String get back => 'Atrás';

  @override
  String stepLabel(int n, int total) {
    return 'PASO $n DE $total';
  }

  @override
  String get nameTitle => '¿Cómo te llamamos?';

  @override
  String get nameBody =>
      'Lo usamos para saludarte en Inicio. Puedes cambiarlo cuando quieras.';

  @override
  String get yourName => 'Tu nombre';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'Se queda en tu teléfono. Sin cuenta, número de teléfono ni correo.';

  @override
  String get previewOnHome => 'Vista previa en Inicio';

  @override
  String get avatarTitle => 'Elige tu compañero de despertar';

  @override
  String get avatarBody =>
      'Elige un compañero o añade tu propia foto. Puedes cambiarlo cuando quieras.';

  @override
  String get photo => 'Foto';

  @override
  String get addPhoto => 'Añadir una foto';

  @override
  String get photoPrivacy => 'Tu foto se queda en este teléfono.';

  @override
  String get takePhoto => 'Hacer una foto';

  @override
  String get takePhotoSub => 'Usar la cámara';

  @override
  String get chooseGallery => 'Elegir de la galería';

  @override
  String get chooseGallerySub => 'Elige una foto que ya tengas';

  @override
  String get removePicture => 'Quitar imagen';

  @override
  String get removePictureSub => 'Volver a tu inicial';

  @override
  String get cancel => 'Cancelar';

  @override
  String get buddyOwl => 'Búho';

  @override
  String get buddyRooster => 'Gallo';

  @override
  String get buddyCat => 'Gato';

  @override
  String get buddyDog => 'Perro';

  @override
  String get buddyFox => 'Zorro';

  @override
  String get buddyPanda => 'Panda';

  @override
  String get buddyBunny => 'Conejo';

  @override
  String get buddyPenguin => 'Pingüino';

  @override
  String get buddyLion => 'León';

  @override
  String get buddyFrog => 'Rana';

  @override
  String get buddyKoala => 'Koala';

  @override
  String get permTitle => 'Dos permisos rápidos';

  @override
  String get permBody =>
      'Para que tus alarmas suenen y enciendan la pantalla. Puedes cambiarlos cuando quieras en Ajustes.';

  @override
  String get permNotifTitle => 'Notificaciones';

  @override
  String get permNotifBody =>
      'Necesarias para que alarmas y recordatorios suenen y se vean en la pantalla de bloqueo.';

  @override
  String get allow => 'Permitir';

  @override
  String get permLocTitle => 'Ubicación';

  @override
  String get permLocBody =>
      'Solo se usa para alarmas de ubicación y solo mientras una está activa.';

  @override
  String get allowWhileInUse => 'Permitir al usar la app';

  @override
  String get doLater => 'Lo haré más tarde';

  @override
  String get allowed => 'Permitido';

  @override
  String get photoPermissionDenied =>
      'El permiso está desactivado. Actívalo en Ajustes para añadir una foto.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get goodMorning => 'Buenos días';

  @override
  String get goodAfternoon => 'Buenas tardes';

  @override
  String get goodEvening => 'Buenas noches';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done de $total';
  }

  @override
  String get gsLocationSub => 'Suena al llegar a tu parada';

  @override
  String get tools => 'Herramientas';

  @override
  String get compass => 'Brújula';

  @override
  String get stopwatch => 'Cronómetro';

  @override
  String get menu => 'Menú';

  @override
  String get home => 'Inicio';

  @override
  String get alarms => 'Alarmas';

  @override
  String get reminders => 'Recordatorios';

  @override
  String get notes => 'Notas';

  @override
  String get addAlarm => 'Añadir alarma';

  @override
  String get comingSoon => 'Próximamente';

  @override
  String get drawerSettings => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get appLanguage => 'Idioma de la app';

  @override
  String phoneLanguage(String language) {
    return 'Idioma del teléfono: $language';
  }

  @override
  String get noLanguagesFound => 'No se encontraron idiomas';

  @override
  String get save => 'Guardar';

  @override
  String get langNameEn => 'inglés';

  @override
  String get langNameEs => 'español';

  @override
  String get langNamePt => 'portugués';

  @override
  String get langNameFr => 'francés';

  @override
  String get langNameHi => 'hindi';

  @override
  String get langNameGu => 'guyaratí';

  @override
  String get langNameJa => 'japonés';

  @override
  String get langNameDe => 'alemán';

  @override
  String get langNameRu => 'ruso';

  @override
  String get nextAlarm => 'Próxima alarma';

  @override
  String get snooze => 'Posponer';

  @override
  String get stop => 'Detener';

  @override
  String ringsIn(int h, int m) {
    return 'Suena en $h h $m min';
  }

  @override
  String snoozeFor(int minutes) {
    return 'Posponer $minutes min';
  }

  @override
  String get defaultAlarmLabel => 'Despertar';

  @override
  String get timeAm => 'a. m.';

  @override
  String get timePm => 'p. m.';

  @override
  String get clock24Suffix => '';

  @override
  String get today => 'Hoy';

  @override
  String get tomorrow => 'Mañana';

  @override
  String get yesterday => 'Ayer';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time se cerró';

  @override
  String get killWarningBody =>
      'Abre la app de nuevo para que tus alarmas suenen a tiempo.';

  @override
  String get alarmNotifBody => 'Toca para detener o posponer';

  @override
  String get reminderNotifTitle => 'Recordatorio';

  @override
  String get markDone => 'Marcar como hecho';

  @override
  String get planYourDay => 'Planifica tu día';

  @override
  String get locationAlarms => 'Alarmas por ubicación';

  @override
  String get goals => 'Metas';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String editProfileFor(String name) {
    return 'Editar perfil, $name';
  }

  @override
  String get closeMenu => 'Cerrar menú';

  @override
  String get newNote => 'Nueva nota';

  @override
  String get searchNotes => 'Buscar notas';

  @override
  String get filterAll => 'Todas';

  @override
  String get pinned => 'Fijadas';

  @override
  String get noNotesYet => 'Aún no hay notas';

  @override
  String get noNotesBody => 'Apunta listas, ideas y planes.';

  @override
  String noNotesMatch(String query) {
    return 'Ninguna nota coincide con «$query»';
  }

  @override
  String get noPinnedNotes =>
      'No hay notas fijadas. Mantén pulsada una nota para fijarla.';

  @override
  String get note => 'Nota';

  @override
  String get pin => 'Fijar';

  @override
  String get unpin => 'Desfijar';

  @override
  String get deleteNote => 'Eliminar nota';

  @override
  String get noteDeleted => 'Nota eliminada';

  @override
  String get undo => 'Deshacer';

  @override
  String get titleHint => 'Título';

  @override
  String get startTyping => 'Empieza a escribir';

  @override
  String editedToday(String time) {
    return 'Editada hoy, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'Editada ayer, $time';
  }

  @override
  String editedOn(String date, String time) {
    return 'Editada el $date, $time';
  }

  @override
  String get savedAutomatically => 'Guardado automáticamente';

  @override
  String get saving => 'Guardando…';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorPlain => 'Sin color';

  @override
  String get delete => 'Eliminar';

  @override
  String get dirN => 'Norte';

  @override
  String get dirNE => 'Noreste';

  @override
  String get dirE => 'Este';

  @override
  String get dirSE => 'Sureste';

  @override
  String get dirS => 'Sur';

  @override
  String get dirSW => 'Suroeste';

  @override
  String get dirW => 'Oeste';

  @override
  String get dirNW => 'Noroeste';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'Brújula apuntando al $direction, $degrees grados';
  }

  @override
  String get location => 'Ubicación';

  @override
  String get accuracy => 'Precisión';

  @override
  String get accuracyHigh => 'Alta';

  @override
  String get accuracyMedium => 'Media';

  @override
  String get accuracyLow => 'Baja';

  @override
  String get allowLocation => 'Permitir ubicación';

  @override
  String get compassTip =>
      'Mantén el teléfono plano. Muévelo en forma de ocho para calibrarlo.';

  @override
  String get noCompassTitle => 'Este teléfono no tiene brújula';

  @override
  String get noCompassBody =>
      'Este teléfono no tiene el sensor que necesita la brújula.';

  @override
  String get readyWhenYouAre => 'Listo cuando quieras';

  @override
  String lapCurrent(int n, String time) {
    return 'Vuelta $n · $time';
  }

  @override
  String lapN(int n) {
    return 'Vuelta $n';
  }

  @override
  String get lap => 'Vuelta';

  @override
  String get start => 'Iniciar';

  @override
  String get pause => 'Pausar';

  @override
  String get resume => 'Reanudar';

  @override
  String get reset => 'Restablecer';

  @override
  String get fastest => 'Más rápida';

  @override
  String get slowest => 'Más lenta';

  @override
  String get stopwatchTip =>
      'Toca Vuelta mientras corre para guardar cada vuelta. Sigue contando aunque salgas o cierres la app.';

  @override
  String get stopwatchAtZero => 'Cronómetro en cero';

  @override
  String stopwatchRunningLabel(String time) {
    return 'Cronómetro en marcha, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'Cronómetro en pausa, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segundos',
      one: '1 segundo',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'Añadir rápido';

  @override
  String get whatToAdd => '¿Qué quieres añadir?';

  @override
  String get close => 'Cerrar';

  @override
  String get alarm => 'Alarma';

  @override
  String get alarmSub => 'Suena a una hora fija';

  @override
  String get reminder => 'Recordatorio';

  @override
  String get reminderSub => 'Un aviso en el momento justo';

  @override
  String get locationAlarm => 'Alarma por ubicación';

  @override
  String get locationAlarmSub => 'Suena al llegar';

  @override
  String get noteSub => 'Apunta algo';

  @override
  String get planner => 'Planificador';

  @override
  String upcomingCount(int count) {
    return '$count próximos';
  }

  @override
  String get tabUpcoming => 'Próximos';

  @override
  String get tabDone => 'Hechos';

  @override
  String get overdue => 'Vencidos';

  @override
  String get later => 'Más tarde';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'Diario';

  @override
  String get repeatWeekly => 'Semanal';

  @override
  String get repeatOnce => 'Una vez';

  @override
  String get repeat => 'Repetir';

  @override
  String get noReminders => 'Aún no hay recordatorios';

  @override
  String get noRemindersBody => 'Añade uno y te avisaremos a tiempo.';

  @override
  String get noDoneReminders => 'Nada hecho todavía';

  @override
  String get addReminder => 'Añadir recordatorio';

  @override
  String get markedDone => 'Marcado como hecho';

  @override
  String get markNotDone => 'Marcar como pendiente';

  @override
  String get reminderDeleted => 'Recordatorio eliminado';

  @override
  String get newReminder => 'Nuevo recordatorio';

  @override
  String get editReminder => 'Editar recordatorio';

  @override
  String get reminderWhat => '¿Qué quieres que te recordemos?';

  @override
  String get details => 'Detalles';

  @override
  String get optional => 'Opcional';

  @override
  String get when => 'Cuándo';

  @override
  String get pickDate => 'Elegir fecha';

  @override
  String get date => 'Fecha';

  @override
  String get time => 'Hora';

  @override
  String get saveReminder => 'Guardar recordatorio';

  @override
  String get deleteReminder => 'Eliminar recordatorio';

  @override
  String get timePassed => 'Esta hora ya pasó. Elige una más tarde.';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $done de $total hechos';
  }

  @override
  String timeRange(String start, String end) {
    return '$start a $end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$done de $total pasos';
  }

  @override
  String unscheduledCount(int count) {
    return 'Sin hora · $count';
  }

  @override
  String get tagHigh => 'Alta';

  @override
  String get tagGoal => 'Meta';

  @override
  String get newTask => 'Nueva tarea';

  @override
  String get editTask => 'Editar tarea';

  @override
  String get addTask => 'Añadir tarea';

  @override
  String get taskField => 'Tarea';

  @override
  String get day => 'Día';

  @override
  String get starts => 'Empieza';

  @override
  String get noTime => 'Sin hora';

  @override
  String get setTime => 'Elegir hora';

  @override
  String durationMin(int minutes) {
    return '$minutes min';
  }

  @override
  String durationH(int hours) {
    return '$hours h';
  }

  @override
  String durationHMin(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get custom => 'Personalizado';

  @override
  String get duration => 'Duración';

  @override
  String get priority => 'Prioridad';

  @override
  String get priorityLow => 'Baja';

  @override
  String get priorityMedium => 'Media';

  @override
  String get priorityHigh => 'Alta';

  @override
  String get steps => 'Pasos';

  @override
  String get addStep => 'Añadir un paso';

  @override
  String get partOfGoal => 'Parte de una meta';

  @override
  String get none => 'Ninguno';

  @override
  String get remindMe => 'Recordarme';

  @override
  String get remindAtStart => 'Al empezar';

  @override
  String remindBefore(String duration) {
    return '$duration antes';
  }

  @override
  String get addToPlanner => 'Añadir al planificador';

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String get deleteTask => 'Eliminar tarea';

  @override
  String get taskDeleted => 'Tarea eliminada';

  @override
  String taskStartsAt(String time) {
    return 'Empieza a las $time';
  }

  @override
  String get nothingPlanned => 'Nada planeado para este día';

  @override
  String activeCount(int count) {
    return '$count activas';
  }

  @override
  String get addGoal => 'Añadir meta';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$done de $planned';
  }

  @override
  String get checkInsDone => 'registros hechos';

  @override
  String get noGoals => 'Aún no hay metas';

  @override
  String get noGoalsBody => 'Elige algo pequeño para hacer cada día.';

  @override
  String streakDays(int count) {
    return 'Racha de $count días';
  }

  @override
  String moreThisWeek(int count) {
    return '$count más para lograrlo esta semana';
  }

  @override
  String get weekTargetMet => 'Lograda esta semana';

  @override
  String everyDayLinked(String alarm) {
    return 'Cada día · vinculada a tu alarma $alarm';
  }

  @override
  String get everyDayLinkedAny => 'Cada día · vinculada a una alarma';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'Hoy · $value de $target $unit';
  }

  @override
  String get daysDaily => 'Diaria';

  @override
  String get daysWeekdays => 'Entre semana';

  @override
  String daysPerWeek(int count) {
    return '$count días a la semana';
  }

  @override
  String reminderAt(String time) {
    return 'recordatorio a las $time';
  }

  @override
  String weeklyDone(int target, int done) {
    return '$target días a la semana · $done hechos';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'Nueva meta';

  @override
  String get editGoal => 'Editar meta';

  @override
  String get whatsYourGoal => '¿Cuál es tu meta?';

  @override
  String get goalType => 'Tipo';

  @override
  String get dailyHabit => 'Hábito diario';

  @override
  String get weeklyTarget => 'Meta semanal';

  @override
  String get oneTime => 'Una vez';

  @override
  String get whichDays => 'Qué días';

  @override
  String get timesAWeek => 'Veces por semana';

  @override
  String get goalIcon => 'Icono';

  @override
  String get off => 'Desactivado';

  @override
  String get trackStreak => 'Seguir mi racha';

  @override
  String get goalReminderInfo =>
      'Se añade un recordatorio diario a Recordatorios.';

  @override
  String get saveGoal => 'Guardar meta';

  @override
  String get deleteGoal => 'Eliminar meta';

  @override
  String get goalDeleted => 'Meta eliminada';

  @override
  String countIt(int target, String unit) {
    return 'Contarlo · $target $unit';
  }

  @override
  String onDate(String date) {
    return 'El $date';
  }

  @override
  String get completed => 'Completada';

  @override
  String get decrease => 'Reducir';

  @override
  String get increase => 'Aumentar';

  @override
  String onOffCount(int on, int off) {
    return '$on activas · $off desactivadas';
  }

  @override
  String get addLocationAlarm => 'Añadir alarma de ubicación';

  @override
  String get watchingLocation => 'Siguiendo tu ubicación';

  @override
  String get yourPlaces => 'Tus lugares';

  @override
  String distanceAway(String distance) {
    return 'a $distance';
  }

  @override
  String rangToday(String time) {
    return 'Sonó hoy, $time';
  }

  @override
  String get locationTip =>
      'Elige un punto en el mapa, como tu parada de autobús. Suena una vez al llegar y luego se desactiva sola.';

  @override
  String get locationAlarmDeleted => 'Alarma de ubicación eliminada';

  @override
  String get useMyLocation => 'Usar mi ubicación';

  @override
  String get saveLocationAlarm => 'Guardar alarma de ubicación';

  @override
  String get pinnedPlace => 'Lugar marcado';

  @override
  String get alwaysLocationTitle => 'Sonar con la app cerrada';

  @override
  String get notNow => 'Ahora no';

  @override
  String get locationDenied =>
      'La ubicación está desactivada para Its Time. Actívala en Ajustes para usar alarmas de ubicación.';

  @override
  String locationAlarmAt(String time) {
    return 'Alarma de ubicación · $time';
  }

  @override
  String get locationAlarmOnNotif => 'Hay una alarma de ubicación activa';

  @override
  String metres(String value) {
    return '$value m';
  }

  @override
  String kilometres(String value) {
    return '$value km';
  }

  @override
  String aboutMinutes(int n) {
    return 'unos $n min';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'Sonará cuando estés a $radius. Puedes relajarte.';
  }

  @override
  String ringsAtRadius(String radius) {
    return 'Suena a $radius';
  }

  @override
  String get liveOn => 'Activa';

  @override
  String get openMap => 'Abrir mapa';

  @override
  String get stopTracking => 'Dejar de seguir';

  @override
  String get stopwatchRunning => 'Cronómetro en marcha';

  @override
  String get stopwatchPaused => 'Cronómetro en pausa';

  @override
  String get turnOffToday => 'Desactivar por hoy';

  @override
  String get everyDay => 'Todos los días';

  @override
  String get nextAlarmIn => 'Próxima alarma en';

  @override
  String get noAlarmsOn => 'Ninguna alarma activada';

  @override
  String get todayOnly => 'Solo hoy';

  @override
  String get alarmSwipeTip =>
      'Consejo: desliza una alarma a la izquierda para borrarla';

  @override
  String get alarmDeleted => 'Alarma borrada';

  @override
  String alarmSetFor(String time, String left) {
    return 'Alarma para las $time, en $left';
  }

  @override
  String get newAlarm => 'Nueva alarma';

  @override
  String get editAlarm => 'Editar alarma';

  @override
  String ringsInText(String left) {
    return 'Suena en $left';
  }

  @override
  String get fieldLabel => 'Etiqueta';

  @override
  String get sound => 'Sonido';

  @override
  String get vibrate => 'Vibrar';

  @override
  String get previewAlarm => 'Probar alarma';

  @override
  String get defaultSound => 'Sonido predeterminado';

  @override
  String get alarmSound => 'Sonido de alarma';

  @override
  String get doneAction => 'Listo';

  @override
  String get yourMusicSelected => 'TU MÚSICA · ELEGIDA';

  @override
  String get builtInToneSelected => 'TONO INCLUIDO · ELEGIDO';

  @override
  String fromYourPhone(String length) {
    return 'De tu teléfono · $length';
  }

  @override
  String get fromYourPhonePlain => 'De tu teléfono';

  @override
  String get startFromBestPart => 'Empezar en la mejor parte';

  @override
  String get volume => 'Volumen';

  @override
  String get yourMusic => 'Tu música';

  @override
  String get chooseFromMusic => 'Elegir de tu música';

  @override
  String get musicFormats => 'MP3, M4A, WAV o cualquier canción de tu teléfono';

  @override
  String songStartsAt(String length, String start) {
    return '$length · Empieza en $start';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · Usada hace poco';
  }

  @override
  String get recentlyUsed => 'Usada hace poco';

  @override
  String get builtInTones => 'Tonos incluidos';

  @override
  String get toneMorningBreeze => 'Brisa matinal';

  @override
  String get toneSoftBells => 'Campanas suaves';

  @override
  String get toneClassicBeep => 'Pitido clásico';

  @override
  String get toneCalm => 'Tranquilo';

  @override
  String get toneGentle => 'Suave';

  @override
  String get toneLoud => 'Fuerte';

  @override
  String get getLouderSlowly => 'Subir el volumen poco a poco';

  @override
  String get play => 'Reproducir';

  @override
  String get songNotAdded => 'No se pudo añadir esa canción';

  @override
  String get chooseSong => 'Elige una canción';

  @override
  String get searchSongs => 'Buscar canciones';

  @override
  String get noSongsOnPhone => 'No hay canciones en este teléfono';

  @override
  String get noMatchingSongs => 'No hay canciones que coincidan';

  @override
  String get musicAccessTitle => 'Permite el acceso a tu música';

  @override
  String get musicAccessBody =>
      'Elige cualquier canción de tu teléfono para despertarte. Se queda en este teléfono.';

  @override
  String get browseFiles => 'Buscar en archivos';

  @override
  String get unknownArtist => 'Artista desconocido';

  @override
  String startPointAt(String time) {
    return 'Punto de inicio, $time';
  }

  @override
  String get tapToChangeProfile => 'Toca para cambiar el nombre o la foto';

  @override
  String get settingsProfile => 'Perfil';

  @override
  String get settingsNotifications => 'Notificaciones';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsMore => 'Más';

  @override
  String get settingName => 'Nombre';

  @override
  String get profilePicture => 'Foto de perfil';

  @override
  String get notificationsSub => 'Recordatorios, metas y consejos';

  @override
  String get reminderAlerts => 'Avisos de recordatorios';

  @override
  String get goalNudges => 'Avisos de metas';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeAuto => 'Auto';

  @override
  String get helpAndFeedback => 'Ayuda y comentarios';

  @override
  String get rateApp => 'Valora It\'s Time';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String appVersion(String version) {
    return 'It\'s Time · Versión $version';
  }

  @override
  String get notifPausedNote =>
      'Los recordatorios y avisos de metas están en pausa. Las alarmas siguen sonando, porque las pones tú.';

  @override
  String get notifOffInPhone =>
      'Las notificaciones están desactivadas en los ajustes del teléfono';

  @override
  String get yourPicture => 'Tu foto';

  @override
  String get changePicture => 'Cambiar foto';

  @override
  String get discardChangesTitle => '¿Descartar cambios?';

  @override
  String get discard => 'Descartar';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String nextAlarmWithLabel(String label) {
    return 'Próxima alarma · $label';
  }

  @override
  String get noAlarmSet => 'Sin alarmas';

  @override
  String ringsWithin(String radius) {
    return 'Suena a $radius';
  }

  @override
  String get addAPlace => 'Añade un lugar';

  @override
  String get streak => 'Racha';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return 'quedan $count';
  }

  @override
  String get noRemindersShort => 'Sin recordatorios';

  @override
  String get tapToAddOne => 'Toca para añadir';

  @override
  String get weatherUnavailable => 'Tiempo no disponible';

  @override
  String get weatherClear => 'Despejado';

  @override
  String get weatherPartlyCloudy => 'Parcialmente nublado';

  @override
  String get weatherCloudy => 'Nublado';

  @override
  String get weatherFog => 'Niebla';

  @override
  String get weatherDrizzle => 'Llovizna';

  @override
  String get weatherRain => 'Lluvia';

  @override
  String get weatherSnow => 'Nieve';

  @override
  String get weatherStorm => 'Tormenta';

  @override
  String get weatherWindy => 'Ventoso';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed km/h';
  }

  @override
  String get live => 'En vivo';

  @override
  String get onTheWayTo => 'De camino a';

  @override
  String ringsAtRelax(String radius) {
    return 'Sonará a $radius. Puedes relajarte.';
  }

  @override
  String get placeWork => 'Trabajo';

  @override
  String get placeBusStop => 'Parada';

  @override
  String get placeStation => 'Estación';

  @override
  String get placeOther => 'Otro';

  @override
  String get trackingNow => 'Siguiendo ahora';

  @override
  String get everyWeekday => 'Cada día laborable';

  @override
  String reminderNote(String note) {
    return 'Recordatorio: $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return 'Sonó el $day, $time';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'Al llegar · a $radius';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'Al salir · a $radius';
  }

  @override
  String get onArrivalWeekdays => 'Al llegar · lun a vie';

  @override
  String get whenLeaveWeekdays => 'Al salir · lun a vie';

  @override
  String get stepFindPlace => 'Busca el lugar';

  @override
  String get stepConfirmAddress => 'Confirma la dirección';

  @override
  String get stepAlarmDetails => 'Detalles de la alarma';

  @override
  String get whereShouldItRing => '¿Dónde debe sonar?';

  @override
  String get searchPlaceOrAddress => 'Busca un lugar o dirección';

  @override
  String get currentLocation => 'Ubicación actual';

  @override
  String get useWhereIAm => 'Usar dónde estoy';

  @override
  String get pickOnMap => 'Elegir en el mapa';

  @override
  String get dropAPin => 'Pon tú la chincheta';

  @override
  String get recentPlaces => 'Recientes';

  @override
  String get dragMapTip => 'Arrastra el mapa para mover la chincheta';

  @override
  String get findingAddress => 'Buscando la dirección…';

  @override
  String get change => 'Cambiar';

  @override
  String get confirmPlace => 'Confirmar lugar';

  @override
  String get placeName => 'Nombre';

  @override
  String get ringMe => 'Avisarme';

  @override
  String get whenIArrive => 'Al llegar';

  @override
  String get whenILeave => 'Al salir';

  @override
  String get withinLabel => 'Distancia';

  @override
  String get everyTime => 'Cada vez';

  @override
  String get addANote => 'Añadir una nota';

  @override
  String get editLocationAlarm => 'Editar alarma de lugar';

  @override
  String get deleteLocationAlarmTitle => '¿Eliminar esta alarma de lugar?';

  @override
  String get deleteLocationAlarmBody => 'Dejará de vigilar este lugar.';

  @override
  String get locationAlarmSaved => 'Alarma de lugar guardada';

  @override
  String get mapType => 'Tipo de mapa';

  @override
  String get mapStandard => 'Estándar';

  @override
  String get mapStandardSub => 'Calles y lugares';

  @override
  String get mapSatellite => 'Satélite';

  @override
  String get mapSatelliteSub => 'Fotos reales desde arriba';

  @override
  String get mapTerrain => 'Relieve';

  @override
  String get mapTerrainSub => 'Colinas y curvas de nivel';

  @override
  String get mapTransit => 'Transporte';

  @override
  String get mapTransitSub => 'Líneas de bus y tren';

  @override
  String mapTypeChange(String type) {
    return 'Tipo de mapa: $type. Cambiar';
  }

  @override
  String get onTheMap => 'En el mapa';

  @override
  String get showMyPlaces => 'Mostrar mis lugares';

  @override
  String get showMyPlacesSub => 'Todas tus alarmas de lugar en el mapa';

  @override
  String get showRingCircles => 'Mostrar círculos';

  @override
  String get showRingCirclesSub => 'La distancia a la que suena cada una';

  @override
  String get followMe => 'Seguirme';

  @override
  String get followMeSub => 'Mantener el mapa centrado en ti';

  @override
  String get trackingLabel => 'Siguiendo';

  @override
  String ringsHere(String radius) {
    return 'Suena aquí · $radius';
  }

  @override
  String get toGo => 'restantes';

  @override
  String get aboutLabel => 'aprox.';

  @override
  String get arriveLabel => 'llegada';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String get batterySaverOn =>
      'Ahorro de batería activado. Revisamos más a menudo al acercarte.';

  @override
  String get ringNow => 'Sonar ya';

  @override
  String get almostThere => '¡Ya casi llegas!';

  @override
  String get youveLeft => '¡Has salido!';

  @override
  String getReadyToGetOff(String distance) {
    return 'A $distance · prepárate para bajar';
  }

  @override
  String get dontForgetAnything => 'No olvides nada';

  @override
  String remindAtRadius(String radius) {
    return 'Avisar a $radius';
  }

  @override
  String get imHereStopAlarm => 'Ya llegué, parar';

  @override
  String get noPlacesFoundHint =>
      'No se encontraron lugares. Prueba con un punto cercano.';

  @override
  String get cantSearchNow => 'No se puede buscar ahora. Revisa tu conexión.';

  @override
  String get retry => 'Reintentar';

  @override
  String get clearSearch => 'Borrar';

  @override
  String get needsLocationAccess => 'Necesita acceso a la ubicación';

  @override
  String get backgroundLocationBody =>
      'Para sonar al llegar, It\'s Time necesita tu ubicación en segundo plano. Nunca guardamos ni compartimos adónde vas.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => 'No se pudo guardar. Inténtalo de nuevo.';

  @override
  String get settingsBackupSupport => 'Copia y soporte';

  @override
  String get cloudBackup => 'Copia en la nube';

  @override
  String get cloudBackupSub =>
      'Alarmas, recordatorios y notas a salvo en línea';

  @override
  String get supportId => 'ID de soporte';

  @override
  String get supportIdCopied =>
      'ID de soporte copiado. Compártelo cuando nos contactes.';

  @override
  String get cloudBackupOffTitle => '¿Desactivar la copia en la nube?';

  @override
  String get cloudBackupOffBody =>
      'Se borrará tu copia en línea. Todo se queda en este teléfono.';

  @override
  String get turnOff => 'Desactivar';

  @override
  String get cloudBackupOffFailed =>
      'No se pudo desactivar la copia. Revisa tu conexión e inténtalo de nuevo.';
}
