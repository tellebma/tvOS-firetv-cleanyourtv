# FireFrame Paysages

Adaptation de [FireFrame](https://github.com/dyascj/FireFrame) pour Fire TV. Sur l’accueil, Plex, SmartTube (YouTube), Twitch, Radon Tunes (Apple Music) et Apple TV occupent un dock dépoli d’une seule rangée par défaut. Avec la flèche **Bas**, le dock remonte sur le même paysage et révèle la sélection d’applications par rangées de cinq. Elle regroupe CANAL+, Paramount+, Prime Video, Netflix, Internet, Jellyfin, l’Appstore, ARTE, HBO Max, Crunchyroll et Spotify, selon les applications installées. La tuile Internet utilise un pictogramme de globe et ouvre Silk. La tuile sélectionnée rétrécit légèrement pour afficher son nom. **Haut** depuis la première rangée, **Retour** ou **Accueil** ramènent au dock. Le bouton grille ouvre le catalogue. **Applications masquées**, dans les réglages de FireFrame, permet de réafficher Amazon Photos, miniTV, Live Shopping, Kids, News ou les autres tuiles masquées. [Référence visuelle du dock](https://github.com/NikhilSiddhu/firetv-tvos/blob/de7c3f8/shots/60_HOME_SHIPPED.png)

Le titre du favori sélectionné et les indicateurs du dock s’affichent au-dessus du paysage. L’horloge est placée en haut à gauche. **Titre de l’app sur l’accueil**, dans les réglages du dock, permet de masquer le titre et les indicateurs. La comparaison avec le projet de référence est consignée dans [la revue des fonctionnalités](REFERENCE.md).

Le diaporama reprend sept paysages du thème Nature Calm, préparés en **3840 × 2160** à partir des originaux Wikimedia Commons. Le recadrage 16:9 réduit la taille des originaux et la saturation est renforcée de 16 %. Les mêmes fichiers alimentent l’accueil et Aerial Views. Le diaporama avance toutes les cinq minutes et le bouton photo permet d’avancer manuellement. Sur le Stick testé, Fire OS compose l’interface en 1920 × 1080 et la sortie HDMI est en 3840 × 2160. [Crédits et licences Nature Calm](https://github.com/Gathin23/cleanyourtv/blob/e63c720/themes/nature-calm/CREDITS.md)

Sous Windows, le script prépare `001`, `002`, `004`, `005`, `006`, `010` et `012` depuis les crédits du thème. Les originaux et les JPEG préparés sont conservés dans `.local/paysages-4k`. Les JPEG adaptés conservent la licence de l’original, CC BY ou CC BY-SA 4.0 suivant la photo.

```powershell
./Prepare-Paysages.ps1 -CreditsPath .local/sources/cleanyourtv/themes/nature-calm/CREDITS.md
```

## Construire sous Windows

Utiliser PowerShell 7, un JDK 17, Android SDK Platform 34 et Build Tools 34.0.0. `FIREFRAME_KEYSTORE_PASS` doit être disponible dans l’environnement de la session.

```powershell
git clone https://github.com/dyascj/FireFrame.git .local/FireFrame
git -C .local/FireFrame checkout 9d73ed5197adede16b6c3bd8895c9f3af63ea9e5
git -C .local/FireFrame apply "$PWD/fireframe-paysages.patch"

./Build-FireFrame.ps1 -Source .local/FireFrame `
  -PlatformJar "$env:ANDROID_SDK_ROOT/platforms/android-34/android.jar" `
  -BuildTools "$env:ANDROID_SDK_ROOT/build-tools/34.0.0" `
  -Jdk $env:JAVA_HOME -Keystore .local/fireframe-paysages.jks
```

Le script indique le chemin de l’APK signé. Conserver le même magasin de clés pour installer de futures versions par-dessus. L’APK personnalisé a son propre identifiant (`com.fireframe.paysages`) et ses mises à jour se construisent depuis ce dépôt. Fire OS continue de gérer les mises à jour du Stick.

## Installer et configurer

Utiliser [la connexion ADB autorisée par la Fire TV](https://developer.amazon.com/docs/fire-tv/connecting-adb-to-device). Indiquer l’adresse de la Fire TV dans `$Serial`, puis installer l’APK et ouvrir l’application.

```powershell
adb connect $Serial
adb -s $Serial install -r $Apk
adb -s $Serial shell am start -n com.fireframe.paysages/com.fireframe.home.MainActivity `
  --es set 'bg_source=photos,dock_style=band,home_shortcuts=scroll,dock_size=normal,dock_fit=off,icons=color,labels=focus,down_apps=on,hud=on,recent=off,clock=24' --es slide 5
```

Pour importer des paysages, copier les JPEG dans un dossier de transfert propre sous `/data/local/tmp`, lisible par l’application, puis ouvrir le launcher avec `--es fromdir <dossier> --es slide 5`. FireFrame copie les images dans son espace et peut gérer le diaporama hors ligne. Conserver la copie des anciens JPEG si l’on veut les réimporter. Supprimer le dossier temporaire après contrôle visuel. Le tutoriel de premier lancement peut être passé avec **Skip**.

Pour intégrer la touche Accueil, utiliser le service d’accessibilité **FireFrame Paysages · Accueil**. Amazon reste le gestionnaire HOME sur la 4K Plus sous Fire OS 8.1.6.0 testée. FireFrame réagit à l’ouverture du launcher natif, qui peut apparaître brièvement. Ajouter `com.fireframe.paysages/com.fireframe.home.HomeService` à `enabled_accessibility_services` avec le mécanisme documenté par [FireFrame](https://github.com/dyascj/FireFrame#how-the-home-button-works). Conserver les autres services éventuellement présents et activer `accessibility_enabled`. N’activer qu’une seule variante de FireFrame à la fois. La roue dentée donne aussi accès aux réglages natifs et à l’accueil Amazon.

## Centre de contrôle

Sur l’accueil, sélectionner l’icône des **curseurs**, juste à gauche de la roue dentée, ou appuyer sur **Retour** quand le titre de l’app est activé. Le panneau donne accès au réseau, à **Image et son**, aux réglages natifs, au paysage suivant, à la réorganisation et aux raccourcis web. La tuile **Économiseur** lance l’aperçu si Aerial Views est installé. Le minuteur de veille propose 15, 30, 60 ou 90 minutes et utilise le service d’accessibilité déjà installé. Le réglage du minuteur est effacé au redémarrage du service. Les prévisions sur cinq jours apparaissent après configuration d’une ville dans FireFrame. En présence d’un flux audio, le panneau propose les commandes de transport que l’application média reçoit via Android. **Retour** ferme le panneau. Sur le Stick testé sous Fire OS 8.1.6.0, l’appui long sur **Accueil** ouvre le panneau système Amazon. [Référence visuelle du panneau](https://github.com/getisolated/canvasOS/blob/cdb30be/docs/screenshots/centre-de-controle.png)

**Raccourcis web** permet d’ajouter, de modifier ou de retirer des liens HTTPS. FireFrame enregistre les raccourcis localement et les ouvre dans le navigateur Fire TV. Le menu est également accessible depuis la roue dentée.

## Économiseur de paysages

Installer [Aerial Views 1.9.1](https://github.com/theothernt/AerialViews/releases/tag/1.9.1) depuis sa publication officielle et copier les sept photos dans `/sdcard/Pictures/FireFramePaysages`. Dans Aerial Views, sélectionner le dossier dans **Sources vidéo → Stockage local**, autoriser l’accès aux médias et désactiver les sources en ligne si on souhaite limiter le diaporama aux paysages locaux. Tester la source et lancer l’aperçu en plein écran avant de la définir comme économiseur.

Relever les valeurs initiales. Sur la 4K Plus AFTMA08C15 sous Fire OS 8.1.6.0 testée, les deux préférences ci-dessous ont suffi et le déclenchement au délai d’inactivité existant a été vérifié.

```powershell
adb -s $Serial shell settings get secure screensaver_components
adb -s $Serial shell settings get secure screensaver_default_component
adb -s $Serial shell settings put secure screensaver_components com.neilturner.aerialviews/.ui.screensaver.DreamActivity
adb -s $Serial shell settings put secure screensaver_default_component com.neilturner.aerialviews/.ui.screensaver.DreamActivity
```

Pour restaurer l’économiseur natif, remettre chacune des deux valeurs relevées avec `settings put secure` ou supprimer une préférence avec `settings delete secure` si sa valeur initiale était `null`. Sur ce Stick, les deux valeurs initiales étaient `com.amazon.ftv.screensaver/.app.services.ScreensaverService`. Ensuite, désinstaller Aerial Views depuis Fire OS ou avec `adb -s $Serial uninstall com.neilturner.aerialviews`. Les sept JPEG copiés dans `Pictures/FireFramePaysages` peuvent être supprimés indépendamment. FireFrame garde ses propres copies pour l’accueil.

## Restaurer l’accueil Amazon

Pour revenir ponctuellement, ouvrir la roue dentée de FireFrame puis **Amazon home screen**. Pour désactiver la redirection, ouvrir **FireFrame settings** et basculer **Block Amazon home screen** sur **Off**. Pour désinstaller l’adaptation, ouvrir les réglages natifs puis **Applications → Gérer les applications installées → FireFrame Paysages → Désinstaller**. Cette désinstallation efface ses favoris, réglages et copies de fonds.

Avec ADB, la désinstallation ciblée est `adb -s $Serial uninstall com.fireframe.paysages`. Vérifier ensuite que la liste de services d’accessibilité n’inclut plus sa composante, que les autres services restent présents et qu’Accueil ouvre Amazon. Si l’état initial était `enabled_accessibility_services=null` et `accessibility_enabled=0`, sans service ajouté depuis, restaurer avec `settings delete secure enabled_accessibility_services` et `settings put secure accessibility_enabled 0` sur le Stick. Les applications de streaming s’administrent individuellement depuis Fire OS.

Le format d’heure de Fire OS est indépendant de l’accueil personnalisé. S’il a été modifié, rétablir sa valeur initiale avec `settings put system time_12_24 <valeur>` ou `settings delete system time_12_24` si la valeur était `null`.

## Licence

Le code reprend FireFrame sous licence MIT. Les notices et crédits amont restent applicables, y compris les [ressources tierces](https://github.com/dyascj/FireFrame/blob/9d73ed5197adede16b6c3bd8895c9f3af63ea9e5/THIRD_PARTY_NOTICES.md). Les tuiles utilisent les bannières des applications installées et le pictogramme YouTube de Simple Icons pour identifier le service ouvert par SmartTube. Une image locale facultative `app/assets/ui/youtube-wordmark.jpg` dans les sources FireFrame permet d’afficher le pictogramme et le nom ensemble dans la tuile. FireFrame cadre cette image en 16:9 à l’affichage.
