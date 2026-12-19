# Le Village Maudit

Le Loup-Garou entre amis, sur téléphone (projet privé).

## Stack
- **Flutter** (iOS + Android), rendu Impeller.
- Effets GPU sur mesure en GLSL (`shaders/`) : ciel nocturne et brume, reflet doré des cartes.

## Organisation
```
lib/
  core/        thème, shaders, widgets partagés (ciel, bouton doré)
  features/
    roles/     les 33 cartes (données + dessin de la carte)
    reveal/    écran 4 : découverte du rôle en secret
    dev/       menu provisoire pour essayer les écrans
assets/roles/  illustrations 01.jpg → 33.jpg (ordre du jeu)
```

## Lancer
```
flutter pub get
flutter run
flutter test
```
