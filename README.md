# Opisz zdjęcie

Aplikacja Flutter: wczytujesz zdjęcie z galerii lub aparatu, a model **OpenAI gpt-4o** opisuje po polsku, co na nim widać.

## Wymagania

- Flutter 3.35+ (Dart 3.9+)
- Klucz API OpenAI z dostępem do modelu `gpt-4o`

## Uruchomienie

```bash
flutter pub get
flutter run
```

Web (podgląd UI):

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 46123
```

> **Uwaga o webie:** przeglądarka blokuje bezpośrednie wywołania OpenAI (CORS). Opis AI działa na **Androidzie / iOS**. Na webie możesz przetestować wybór zdjęcia i UI.

## Klucz API

Po starcie aplikacji otwórz ikonę **klucza** w prawym górnym rogu i wklej klucz `sk-...`.  
Zostaje zapisany lokalnie (`SharedPreferences`).

Albo przekaż klucz przy starcie:

```bash
flutter run --dart-define=OPENAI_API_KEY=sk-twoj-klucz
```

## Jak działa

1. Wybierasz zdjęcie (galeria / aparat).
2. Naciskasz **Opisz zdjęcie**.
3. Aplikacja wysyła obraz (base64) do `https://api.openai.com/v1/chat/completions`.
4. Pokazuje opis po polsku.

## Struktura

```
lib/
  main.dart
  theme/app_theme.dart
  services/api_key_store.dart
  services/vision_service.dart
  screens/home_screen.dart
  screens/settings_screen.dart
```
