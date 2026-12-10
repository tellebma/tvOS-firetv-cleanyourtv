# FireFrame Paysages

Adaptation de [FireFrame](https://github.com/dyascj/FireFrame) pour Fire TV. Deux rangées affichent des tuiles horizontales de même format sur un paysage. Plex, SmartTube (YouTube), Twitch et Radon Tunes (Apple Music) sont les favoris. CANAL+, Apple TV, Netflix et Prime Video apparaissent en dessous quand ces applications sont installées. La flèche Bas passe à la deuxième rangée, puis ouvre la grille complète au second appui. Le bouton grille en haut ouvre directement toutes les applications.

La personnalisation utilise les photos [Nature Calm de CleanYourTV](https://github.com/Gathin23/cleanyourtv/tree/e63c720/themes/nature-calm). Les photos restent soumises à leurs licences Creative Commons. Les crédits et les originaux sont référencés dans le [fichier du thème](https://github.com/Gathin23/cleanyourtv/blob/e63c720/themes/nature-calm/CREDITS.md). Les fichiers utilisés sont `001`, `002`, `004`, `005`, `006`, `010` et `012`. Le diaporama avance toutes les cinq minutes et le bouton photo permet d’avancer manuellement.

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
  --es set 'bg_source=photos,dock_style=tiles,dock_size=normal,dock_fit=off,icons=color,labels=focus,down_apps=on,hud=on,recent=off,clock=24' --es slide 5
```

Pour importer des paysages, copier les JPEG dans un dossier de transfert propre sous `/data/local/tmp`, lisible par l’application, puis ouvrir le launcher avec `--es fromdir <dossier> --es slide 5`. FireFrame copie les images dans son espace et peut gérer le diaporama hors ligne. Supprimer le dossier temporaire après contrôle visuel. Le tutoriel de premier lancement peut être passé avec **Skip**.

Pour intégrer la touche Accueil, utiliser le service d’accessibilité **FireFrame Paysages · Accueil**. L’intégration conserve le launcher natif Amazon, qui reste le gestionnaire HOME dans Fire OS. Ajouter `com.fireframe.paysages/com.fireframe.home.HomeService` à `enabled_accessibility_services` avec le mécanisme documenté par [FireFrame](https://github.com/dyascj/FireFrame#how-the-home-button-works). Conserver les autres services éventuellement présents et activer `accessibility_enabled`. N’activer qu’une seule variante de FireFrame à la fois. Le menu rapide de FireFrame est accessible par appui long sur Accueil. La roue dentée donne aussi accès aux réglages natifs et à l’accueil Amazon.

## Restaurer l’accueil Amazon

Pour revenir ponctuellement, ouvrir la roue dentée de FireFrame puis **Amazon home screen**. Pour désactiver la redirection, ouvrir **FireFrame settings** et basculer **Block Amazon home screen** sur **Off**. Pour désinstaller l’adaptation, ouvrir les réglages natifs puis **Applications → Gérer les applications installées → FireFrame Paysages → Désinstaller**. Cette désinstallation efface ses favoris, réglages et copies de fonds.

Avec ADB, la désinstallation ciblée est `adb -s $Serial uninstall com.fireframe.paysages`. Vérifier ensuite que la liste de services d’accessibilité n’inclut plus sa composante, que les autres services restent présents et qu’Accueil ouvre Amazon. Si l’état initial était `enabled_accessibility_services=null` et `accessibility_enabled=0`, sans service ajouté depuis, restaurer avec `settings delete secure enabled_accessibility_services` et `settings put secure accessibility_enabled 0` sur le Stick. Les applications de streaming s’administrent individuellement depuis Fire OS.

Le format d’heure de Fire OS est indépendant de l’accueil personnalisé. S’il a été modifié, rétablir sa valeur initiale avec `settings put system time_12_24 <valeur>` ou `settings delete system time_12_24` si la valeur était `null`.

## Licence

Le code reprend FireFrame sous licence MIT. Les notices et crédits amont restent applicables, y compris les [ressources tierces](https://github.com/dyascj/FireFrame/blob/9d73ed5197adede16b6c3bd8895c9f3af63ea9e5/THIRD_PARTY_NOTICES.md). Les tuiles utilisent les bannières des applications installées et le pictogramme YouTube de Simple Icons pour identifier le service ouvert par SmartTube.
