# الصلاحيات

ما يطلبه كل تطبيق، ولماذا، وكيف تلغيه. حذف التطبيق يلغي صلاحياته كلها.

## تُمنح عبر سكربت التثبيت

| التطبيق | الصلاحية | السبب | الإلغاء عبر `adb shell` |
|---|---|---|---|
| `io.azhal.tv` | `SYSTEM_ALERT_WINDOW` | تنبيه الأذان والإقامة فوق ما تشاهده | `appops set io.azhal.tv SYSTEM_ALERT_WINDOW default` |
| `io.azhal.tv` | `WRITE_SETTINGS` | خيار «شاشة السكون بعد» فقط | `appops set io.azhal.tv WRITE_SETTINGS default` |
| `io.azhal.tv` | خدمة وصول `ButtonService` | زر «كل التطبيقات» في الريموت. لا تقرأ محتوى الشاشة: `canRetrieveWindowContent="false"` | من إعدادات التلفزيون: إمكانية الوصول |
| `io.azhal.lab` | `WRITE_SECURE_SETTINGS` | تغيير DNS الخاص فقط، بعد موافقتك داخل التطبيق | `pm revoke io.azhal.lab android.permission.WRITE_SECURE_SETTINGS` |
| `io.azhal.lab` | `GET_USAGE_STATS` | استهلاك كل تطبيق للإنترنت | `appops set io.azhal.lab GET_USAGE_STATS default` |
| `io.azhal.shield` | `READ_EXTERNAL_STORAGE` | فحص مجلد التنزيلات | `pm revoke io.azhal.shield android.permission.READ_EXTERNAL_STORAGE` |
| `io.azhal.shield` | `GET_USAGE_STATS` | تنبيه الرفع غير المعتاد | `appops set io.azhal.shield GET_USAGE_STATS default` |

## يمنحها أندرويد عند التثبيت

| التطبيق | الصلاحية | السبب |
|---|---|---|
| الثلاثة | `INTERNET`، `ACCESS_NETWORK_STATE` | المباريات والمواقيت والصوت، ومعرفة انقطاع الشبكة |
| `io.azhal.tv` | `USE_EXACT_ALARM`، `RECEIVE_BOOT_COMPLETED` | الأذان في وقته بالضبط، وبعد إعادة التشغيل |
| `io.azhal.tv` | `FOREGROUND_SERVICE`، `FOREGROUND_SERVICE_MEDIA_PLAYBACK`، `WAKE_LOCK` | القرآن يكمل وأنت تتنقل |
| `io.azhal.tv`، `io.azhal.shield` | `REQUEST_DELETE_PACKAGES` | يفتح نافذة الحذف الرسمية، والقرار لك فيها |
| `io.azhal.lab` | `ACCESS_WIFI_STATE` | قوة الإشارة وسرعة الربط |
| `io.azhal.lab` | `KILL_BACKGROUND_PROCESSES` | إغلاق التطبيقات العاملة في الخلفية عندما تطلب ذلك |
| `io.azhal.shield` | `QUERY_ALL_PACKAGES` | فحص كل التطبيقات المثبّتة |
