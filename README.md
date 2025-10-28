# Rijschool iOS App (SwiftUI, Firebase Auth)

Moderne iOS 16+ app waarin leerlingen zich registreren, e-mail verifiëren en daarna reserveringen kunnen beheren.

## Vereisten
- Xcode 15+
- iOS 16+
- Swift 5.9+
- Firebase (SPM): FirebaseCore, FirebaseAuth
- Voeg je `GoogleService-Info.plist` toe aan de app target

## Installatie
1. Open Xcode → maak nieuw **App** project (SwiftUI, iOS 16+), bijvoorbeeld *Rijschool*.
2. **File > Add Packages…** → voeg `https://github.com/firebase/firebase-ios-sdk` toe.
   - Selecteer **FirebaseCore** en **FirebaseAuth** voor je app target.
3. Plaats `GoogleService-Info.plist` in de projectbundle.
4. Kopieer de mappen en bestanden uit deze repo in je project (selecteer **Create groups** en vink **Add to targets** aan).
5. Build & run.

## Navigatie
- **AppState** beheert: `.loggedOut`, `.emailUnverified(email)`, `.ready`.
- Login: verified → Reserveringen, anders → VerifyEmail.
- Register: stuurt direct verificatiemail en gaat naar VerifyEmail.
- VerifyEmail: "Ik heb bevestigd" (reload), "Stuur opnieuw" (60s throttle), "Uitloggen".
- Reserveringen: mock lijst + "Maak reservering", met "Uitloggen".

## Validatie
- E-mail: eenvoudige regex
- Wachtwoord: min. 8 tekens en 1 cijfer

## Foutmeldingen (NL)
- Worden gemapt via `AuthError` en getoond in `ErrorBanner`.

## Testen
- Open Test navigator en run (`⌘U`).
- Bevat unit-tests voor AuthServiceMock + ViewModels.

## Bekende valkuilen
- Voeg Firebase via **SPM** toe, anders compileert `import FirebaseAuth/Core` niet.
- Kies bij het toevoegen van mappen in Xcode **Create groups** (gele map), niet **Folder references** (blauwe map).
- Tests importeren module **Rijschool**. Pas dit aan als je app-target een andere modulenaam heeft.
