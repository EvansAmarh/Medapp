import 'package:flutter/widgets.dart';

import '../models/verification.dart';
import '../services/auth_service.dart';
import '../services/nfc_service.dart';
import '../features/admin/product_filter.dart';
import 'constants.dart';

/// All user-facing text, in English and French.
///
/// Each string is written once with every language next to it, so a missing
/// translation is a compile error. To add a language: add it to
/// [supportedLocales], add a named parameter to [_t], and fill it in below.
class S {
  const S._(this._lang);

  final String _lang;

  static const supportedLocales = [Locale('en'), Locale('fr')];

  static S of(BuildContext context) =>
      S._(Localizations.localeOf(context).languageCode);

  String _t({required String en, required String fr}) =>
      _lang == 'fr' ? fr : en;

  String _plural(int n, {required String Function(int) one, required String Function(int) other}) =>
      n == 1 ? one(n) : other(n);

  // ---------------------------------------------------------------------------
  // General
  // ---------------------------------------------------------------------------

  String get appName => kAppName;
  String get tagline => _t(en: 'Check your medicine is genuine', fr: 'Vérifiez l\'authenticité de vos médicaments');
  String get loading => _t(en: 'Loading', fr: 'Chargement');
  String get cancel => _t(en: 'Cancel', fr: 'Annuler');
  String get clear => _t(en: 'Clear', fr: 'Effacer');
  String get done => _t(en: 'Done', fr: 'Terminé');
  String get check => _t(en: 'Check', fr: 'Vérifier');
  String get delete => _t(en: 'Delete', fr: 'Supprimer');
  String get tryAgain => _t(en: 'Try again', fr: 'Réessayer');
  String get seeAll => _t(en: 'See all', fr: 'Tout voir');
  String get never => _t(en: 'Never', fr: 'Jamais');
  String get optional => _t(en: 'Optional', fr: 'Facultatif');
  String get unknownProduct => _t(en: 'Unknown product', fr: 'Produit inconnu');
  String get errorGeneric => _t(en: 'Something went wrong. Please try again.', fr: 'Une erreur s\'est produite. Veuillez réessayer.');
  String get errorOffline => _t(en: 'No internet connection, and this pack hasn\'t been checked on this phone before. Connect and try again.', fr: 'Pas de connexion Internet, et cette boîte n\'a jamais été vérifiée sur ce téléphone. Connectez-vous et réessayez.');
  String get actionFailed => _t(en: 'That didn\'t work. Check your connection and try again.', fr: 'L\'opération a échoué. Vérifiez votre connexion et réessayez.');
  String get loadFailed => _t(en: 'Couldn\'t load data', fr: 'Impossible de charger les données');
  String get loadFailedBody => _t(en: 'Check your internet connection, then pull down to refresh.', fr: 'Vérifiez votre connexion Internet, puis tirez vers le bas pour actualiser.');
  String versionLabel(String v) => _t(en: 'Version $v', fr: 'Version $v');

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  String get navVerify => _t(en: 'Verify', fr: 'Vérifier');
  String get navHistory => _t(en: 'History', fr: 'Historique');
  String get navSettings => _t(en: 'Settings', fr: 'Réglages');
  String get navDashboard => _t(en: 'Dashboard', fr: 'Tableau de bord');
  String get navProducts => _t(en: 'Products', fr: 'Produits');

  // ---------------------------------------------------------------------------
  // Verify
  // ---------------------------------------------------------------------------

  String get verifyIdleTitle => _t(en: 'Is your medicine genuine?', fr: 'Votre médicament est-il authentique ?');
  String get verifyIdleBody => _t(en: 'Scan the NFC tag or QR code on the pack to find out in seconds.', fr: 'Scannez la puce NFC ou le QR code de la boîte pour le savoir en quelques secondes.');
  String get verifyScanningTitle => _t(en: 'Hold your phone near the tag', fr: 'Approchez votre téléphone de la puce');
  String get verifyScanningBody => _t(en: 'Touch the back of your phone to the tag on the pack and keep still.', fr: 'Posez le dos de votre téléphone sur la puce de la boîte sans bouger.');
  String get verifyCheckingTitle => _t(en: 'Checking…', fr: 'Vérification…');
  String get scanNfcButton => _t(en: 'Scan NFC tag', fr: 'Scanner la puce NFC');
  String get scanQrButton => _t(en: 'Scan QR code', fr: 'Scanner le QR code');
  String get enterCodeButton => _t(en: 'Type the code instead', fr: 'Saisir le code');
  String get enterCodeTitle => _t(en: 'Enter product code', fr: 'Saisir le code produit');
  String get enterCodeHelp => _t(en: 'The code is printed under the QR code on the pack.', fr: 'Le code est imprimé sous le QR code de la boîte.');
  String get nfcUnavailableBanner => _t(en: 'NFC is off or not available on this phone. Turn it on in your phone\'s settings, or scan the QR code instead.', fr: 'Le NFC est désactivé ou indisponible sur ce téléphone. Activez-le dans les réglages, ou scannez le QR code.');
  String get lastCheck => _t(en: 'Last check', fr: 'Dernière vérification');
  String get scanQrTitle => _t(en: 'Scan QR code', fr: 'Scanner le QR code');
  String get scanQrHint => _t(en: 'Point the camera at the QR code on the pack', fr: 'Pointez l\'appareil photo vers le QR code de la boîte');
  String get torch => _t(en: 'Torch', fr: 'Lampe');
  String get cameraUnavailable => _t(en: 'The camera isn\'t available. Allow camera access for PODA in your phone\'s settings.', fr: 'L\'appareil photo est indisponible. Autorisez l\'accès à l\'appareil photo pour PODA dans les réglages.');

  String nfcFailure(NfcFailureCode code) {
    switch (code) {
      case NfcFailureCode.unavailable:
        return _t(en: 'NFC is off or not supported. Turn it on in settings, or use the QR code.', fr: 'Le NFC est désactivé ou non pris en charge. Activez-le, ou utilisez le QR code.');
      case NfcFailureCode.timeout:
        return _t(en: 'No tag found. Hold the phone closer to the tag and try again.', fr: 'Aucune puce détectée. Rapprochez le téléphone de la puce et réessayez.');
      case NfcFailureCode.cancelled:
        return _t(en: 'Scan cancelled.', fr: 'Scan annulé.');
      case NfcFailureCode.notNdef:
        return _t(en: 'This tag can\'t be read by PODA. It may not be a PODA tag.', fr: 'PODA ne peut pas lire cette puce. Ce n\'est peut-être pas une puce PODA.');
      case NfcFailureCode.empty:
        return _t(en: 'This tag is empty. It hasn\'t been registered.', fr: 'Cette puce est vide. Elle n\'a pas été enregistrée.');
      case NfcFailureCode.notWritable:
        return _t(en: 'This tag is locked and can\'t be written. Use a new tag.', fr: 'Cette puce est verrouillée. Utilisez une nouvelle puce.');
      case NfcFailureCode.readFailed:
        return _t(en: 'Couldn\'t read the tag. Keep the phone still and try again.', fr: 'Lecture impossible. Gardez le téléphone immobile et réessayez.');
      case NfcFailureCode.writeFailed:
        return _t(en: 'Couldn\'t write the tag. Keep the phone still and try again.', fr: 'Écriture impossible. Gardez le téléphone immobile et réessayez.');
    }
  }

  // ---------------------------------------------------------------------------
  // Results
  // ---------------------------------------------------------------------------

  String get resultTitle => _t(en: 'Result', fr: 'Résultat');
  String get productDetails => _t(en: 'Product details', fr: 'Détails du produit');
  String get scannedCode => _t(en: 'Scanned code', fr: 'Code scanné');
  String get productCode => _t(en: 'Product code', fr: 'Code produit');
  String get checkedAt => _t(en: 'Checked', fr: 'Vérifié le');
  String get checkedWith => _t(en: 'Checked with', fr: 'Méthode');
  String get whatToDo => _t(en: 'What to do', fr: 'Que faire');
  String get scanAnother => _t(en: 'Check another pack', fr: 'Vérifier une autre boîte');
  String get resultFromCache => _t(en: 'You\'re offline. This result uses data saved on your phone and may be out of date.', fr: 'Vous êtes hors ligne. Ce résultat utilise des données enregistrées et peut être obsolète.');
  String recallReasonLabel(String reason) => _t(en: 'Recall reason: $reason', fr: 'Motif du rappel : $reason');
  String expiringSoonWarning(int days) => days == 0
      ? _t(en: 'This pack expires today.', fr: 'Cette boîte expire aujourd\'hui.')
      : _plural(days,
          one: (n) => _t(en: 'This pack expires tomorrow.', fr: 'Cette boîte expire demain.'),
          other: (n) => _t(en: 'This pack expires in $n days.', fr: 'Cette boîte expire dans $n jours.'));
  String expiryRelative(int days) {
    if (days == 0) return _t(en: 'Expires today', fr: 'Expire aujourd\'hui');
    if (days > 0) {
      return _plural(days,
          one: (n) => _t(en: 'In 1 day', fr: 'Dans 1 jour'),
          other: (n) => _t(en: 'In $n days', fr: 'Dans $n jours'));
    }
    return _plural(-days,
        one: (n) => _t(en: 'Expired 1 day ago', fr: 'Expiré depuis 1 jour'),
        other: (n) => _t(en: 'Expired $n days ago', fr: 'Expiré depuis $n jours'));
  }

  String methodLabel(ScanMethod method) {
    switch (method) {
      case ScanMethod.nfc:
        return _t(en: 'NFC tag', fr: 'Puce NFC');
      case ScanMethod.qr:
        return _t(en: 'QR code', fr: 'QR code');
      case ScanMethod.manual:
        return _t(en: 'Typed code', fr: 'Code saisi');
    }
  }

  /// Short label for badges.
  String statusLabel(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.genuine:
        return _t(en: 'Genuine', fr: 'Authentique');
      case VerificationStatus.notFound:
        return _t(en: 'Not registered', fr: 'Non enregistré');
      case VerificationStatus.expired:
        return _t(en: 'Expired', fr: 'Expiré');
      case VerificationStatus.recalled:
        return _t(en: 'Recalled', fr: 'Rappelé');
      case VerificationStatus.suspicious:
        return _t(en: 'Suspicious', fr: 'Suspect');
      case VerificationStatus.invalid:
        return _t(en: 'Unreadable', fr: 'Illisible');
    }
  }

  String get statusActive => _t(en: 'Active', fr: 'Actif');

  String statusTitle(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.genuine:
        return _t(en: 'Genuine product', fr: 'Produit authentique');
      case VerificationStatus.notFound:
        return _t(en: 'Not registered', fr: 'Produit non enregistré');
      case VerificationStatus.expired:
        return _t(en: 'Expired', fr: 'Produit expiré');
      case VerificationStatus.recalled:
        return _t(en: 'Recalled – do not use', fr: 'Rappelé – ne pas utiliser');
      case VerificationStatus.suspicious:
        return _t(en: 'Possible counterfeit', fr: 'Contrefaçon possible');
      case VerificationStatus.invalid:
        return _t(en: 'Code not recognised', fr: 'Code non reconnu');
    }
  }

  String statusMessage(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.genuine:
        return _t(en: 'This pack is registered, in date and has not been recalled.', fr: 'Cette boîte est enregistrée, non périmée et n\'a pas été rappelée.');
      case VerificationStatus.notFound:
        return _t(en: 'This code isn\'t in our database. The pack may be counterfeit.', fr: 'Ce code ne figure pas dans notre base. La boîte est peut-être contrefaite.');
      case VerificationStatus.expired:
        return _t(en: 'This pack is registered but past its expiry date.', fr: 'Cette boîte est enregistrée mais sa date de péremption est dépassée.');
      case VerificationStatus.recalled:
        return _t(en: 'This product has been recalled by the supplier.', fr: 'Ce produit a été rappelé par le fournisseur.');
      case VerificationStatus.suspicious:
        return _t(en: 'This code has been scanned on an unusual number of phones. The tag may have been copied onto fake packs.', fr: 'Ce code a été scanné sur un nombre inhabituel de téléphones. La puce a peut-être été copiée sur de fausses boîtes.');
      case VerificationStatus.invalid:
        return _t(en: 'The tag or code doesn\'t contain a valid PODA product code.', fr: 'La puce ou le code ne contient pas de code produit PODA valide.');
    }
  }

  String statusAdvice(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.genuine:
        return '';
      case VerificationStatus.notFound:
      case VerificationStatus.suspicious:
        return _t(en: 'Don\'t take this medicine. Show this result to your pharmacist and buy from a licensed pharmacy.', fr: 'Ne prenez pas ce médicament. Montrez ce résultat à votre pharmacien et achetez en pharmacie agréée.');
      case VerificationStatus.expired:
        return _t(en: 'Don\'t use expired medicine. Return it to a pharmacy for safe disposal.', fr: 'N\'utilisez pas de médicament périmé. Rapportez-le en pharmacie pour élimination.');
      case VerificationStatus.recalled:
        return _t(en: 'Stop using this medicine and return it to the pharmacy where you bought it.', fr: 'Arrêtez ce médicament et rapportez-le à la pharmacie où vous l\'avez acheté.');
      case VerificationStatus.invalid:
        return _t(en: 'Try scanning again. If it still fails, type the code printed on the pack or ask your pharmacist.', fr: 'Réessayez. En cas d\'échec, saisissez le code imprimé sur la boîte ou demandez à votre pharmacien.');
    }
  }

  // ---------------------------------------------------------------------------
  // History
  // ---------------------------------------------------------------------------

  String get historyTitle => _t(en: 'History', fr: 'Historique');
  String get historyEmptyTitle => _t(en: 'No checks yet', fr: 'Aucune vérification');
  String get historyEmptyBody => _t(en: 'Packs you check will appear here, even when you\'re offline.', fr: 'Les boîtes vérifiées apparaîtront ici, même hors ligne.');
  String get clearHistoryTitle => _t(en: 'Clear history', fr: 'Effacer l\'historique');
  String get clearHistoryBody => _t(en: 'Remove all past checks from this phone?', fr: 'Supprimer toutes les vérifications de ce téléphone ?');
  String get historyCleared => _t(en: 'History cleared', fr: 'Historique effacé');

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  String get settingsTitle => _t(en: 'Settings', fr: 'Réglages');
  String get account => _t(en: 'Account', fr: 'Compte');
  String get adminRole => _t(en: 'Admin', fr: 'Administrateur');
  String get staffSignIn => _t(en: 'Staff sign-in', fr: 'Connexion personnel');
  String get staffSignInSubtitle => _t(en: 'For pharmacies and suppliers who register products', fr: 'Pour les pharmacies et fournisseurs qui enregistrent des produits');
  String get signOut => _t(en: 'Sign out', fr: 'Se déconnecter');
  String get signOutTitle => _t(en: 'Sign out?', fr: 'Se déconnecter ?');
  String get signOutBody => _t(en: 'You\'ll go back to the public app.', fr: 'Vous reviendrez à l\'application publique.');
  String get appearance => _t(en: 'Appearance', fr: 'Apparence');
  String get theme => _t(en: 'Theme', fr: 'Thème');
  String get themeSystem => _t(en: 'Auto', fr: 'Auto');
  String get themeLight => _t(en: 'Light', fr: 'Clair');
  String get themeDark => _t(en: 'Dark', fr: 'Sombre');
  String get language => _t(en: 'Language', fr: 'Langue');
  String get languageSystem => _t(en: 'Auto', fr: 'Auto');
  String get privacyAndData => _t(en: 'Privacy & data', fr: 'Confidentialité et données');
  String get privacyTitle => _t(en: 'What PODA stores', fr: 'Ce que PODA enregistre');
  String get privacyBody => _t(
        en: 'Your check history stays on this phone. When you check a pack, PODA sends the product code and a random ID for this installation, so it can spot tags that have been copied onto many packs. It never collects your name, number or location.',
        fr: 'Votre historique reste sur ce téléphone. Lors d\'une vérification, PODA envoie le code produit et un identifiant aléatoire propre à cette installation, afin de repérer les puces copiées sur de nombreuses boîtes. Il ne collecte jamais votre nom, votre numéro ni votre position.',
      );
  String get about => _t(en: 'About', fr: 'À propos');
  String get howItWorksTitle => _t(en: 'How verification works', fr: 'Comment fonctionne la vérification');
  String get howItWorksBody => _t(
        en: 'Each registered pack carries a unique, random code on an NFC tag and a QR code. PODA looks the code up in the supplier\'s database and checks that the pack is registered, in date and not recalled. Because a genuine pack is only scanned by a few phones, a code scanned on more than $kMaxDevicesBeforeFlag different phones is flagged as a likely copy.',
        fr: 'Chaque boîte enregistrée porte un code unique et aléatoire sur une puce NFC et un QR code. PODA recherche ce code dans la base du fournisseur et vérifie que la boîte est enregistrée, non périmée et non rappelée. Une boîte authentique n\'étant scannée que par quelques téléphones, un code scanné sur plus de $kMaxDevicesBeforeFlag téléphones différents est signalé comme copie probable.',
      );

  // ---------------------------------------------------------------------------
  // Sign-in
  // ---------------------------------------------------------------------------

  String get loginTitle => _t(en: 'Staff sign-in', fr: 'Connexion personnel');
  String get loginSubtitle => _t(en: 'Register and manage products', fr: 'Enregistrez et gérez vos produits');
  String get email => _t(en: 'Email', fr: 'E-mail');
  String get password => _t(en: 'Password', fr: 'Mot de passe');
  String get emailInvalid => _t(en: 'Enter a valid email address', fr: 'Saisissez une adresse e-mail valide');
  String get passwordRequired => _t(en: 'Enter your password', fr: 'Saisissez votre mot de passe');
  String get showPassword => _t(en: 'Show password', fr: 'Afficher le mot de passe');
  String get hidePassword => _t(en: 'Hide password', fr: 'Masquer le mot de passe');
  String get forgotPassword => _t(en: 'Forgot password?', fr: 'Mot de passe oublié ?');
  String get signIn => _t(en: 'Sign in', fr: 'Se connecter');
  String get resetTitle => _t(en: 'Reset password', fr: 'Réinitialiser le mot de passe');
  String get resetBody => _t(en: 'Enter your email and we\'ll send you a link to choose a new password.', fr: 'Saisissez votre e-mail et nous vous enverrons un lien pour choisir un nouveau mot de passe.');
  String get sendResetLink => _t(en: 'Send reset link', fr: 'Envoyer le lien');
  String get resetSentTitle => _t(en: 'Check your email', fr: 'Consultez vos e-mails');
  String resetSentBody(String email) => _t(en: 'If an account exists for $email, a reset link is on its way.', fr: 'Si un compte existe pour $email, un lien de réinitialisation vous a été envoyé.');
  String get backToSignIn => _t(en: 'Back to sign-in', fr: 'Retour à la connexion');

  String authFailure(AuthFailureCode code) {
    switch (code) {
      case AuthFailureCode.wrongCredentials:
        return _t(en: 'Email or password is incorrect.', fr: 'E-mail ou mot de passe incorrect.');
      case AuthFailureCode.notAdmin:
        return _t(en: 'This account isn\'t allowed to manage products. Ask an administrator to add you.', fr: 'Ce compte n\'est pas autorisé à gérer les produits. Demandez à un administrateur de vous ajouter.');
      case AuthFailureCode.tooManyAttempts:
        return _t(en: 'Too many attempts. Wait a few minutes and try again.', fr: 'Trop de tentatives. Patientez quelques minutes et réessayez.');
      case AuthFailureCode.network:
        return _t(en: 'No internet connection. Connect and try again.', fr: 'Pas de connexion Internet. Connectez-vous et réessayez.');
      case AuthFailureCode.disabled:
        return _t(en: 'This account has been disabled.', fr: 'Ce compte a été désactivé.');
      case AuthFailureCode.invalidEmail:
        return _t(en: 'Enter a valid email address.', fr: 'Saisissez une adresse e-mail valide.');
      case AuthFailureCode.unknown:
        return _t(en: 'Sign-in failed. Please try again.', fr: 'La connexion a échoué. Veuillez réessayer.');
    }
  }

  // ---------------------------------------------------------------------------
  // Admin: dashboard
  // ---------------------------------------------------------------------------

  String greeting(String firstName) => firstName.isEmpty
      ? _t(en: 'Welcome back', fr: 'Bon retour')
      : _t(en: 'Hello, $firstName', fr: 'Bonjour, $firstName');
  String get stockOverview => _t(en: 'Stock overview', fr: 'Aperçu du stock');
  String get checksThisWeek => _t(en: 'Checks in the last 7 days', fr: 'Vérifications des 7 derniers jours');
  String get needsAttention => _t(en: 'Needs attention', fr: 'À traiter');
  String get allClear => _t(en: 'Nothing flagged or expired. All clear.', fr: 'Rien de signalé ni de périmé. Tout va bien.');
  String get totalChecks => _t(en: 'Total checks', fr: 'Vérifications');
  String checksCount(int n) => _plural(n,
      one: (n) => _t(en: '1 check', fr: '1 vérification'),
      other: (n) => _t(en: '$n checks', fr: '$n vérifications'));
  String problemsCount(int n) => _plural(n,
      one: (n) => _t(en: '1 problem', fr: '1 problème'),
      other: (n) => _t(en: '$n problems', fr: '$n problèmes'));
  String phonesScanned(int n) => _t(en: 'Scanned on $n different phones', fr: 'Scanné sur $n téléphones différents');
  String expiredOn(String date) => _t(en: 'Expired $date', fr: 'Expiré le $date');

  // ---------------------------------------------------------------------------
  // Admin: products
  // ---------------------------------------------------------------------------

  String get newProduct => _t(en: 'New product', fr: 'Nouveau produit');
  String get editProduct => _t(en: 'Edit product', fr: 'Modifier le produit');
  String get searchProducts => _t(en: 'Search name, maker, batch or code', fr: 'Rechercher nom, fabricant, lot ou code');
  String get noProductsTitle => _t(en: 'No products yet', fr: 'Aucun produit');
  String get noProductsBody => _t(en: 'Tap "New product" to register your first pack.', fr: 'Touchez « Nouveau produit » pour enregistrer votre première boîte.');
  String get noMatchesTitle => _t(en: 'No matching products', fr: 'Aucun produit correspondant');
  String get noMatchesBody => _t(en: 'Try another search or filter.', fr: 'Essayez une autre recherche ou un autre filtre.');
  String get filterAll => _t(en: 'All products', fr: 'Tous les produits');
  String get filterExpiringSoon => _t(en: 'Expiring soon', fr: 'Expire bientôt');
  String get filterExpired => _t(en: 'Expired', fr: 'Expirés');
  String get filterRecalled => _t(en: 'Recalled', fr: 'Rappelés');
  String get filterFlagged => _t(en: 'Flagged as copied', fr: 'Copie suspectée');

  String filterLabel(ProductFilter f) {
    switch (f) {
      case ProductFilter.all:
        return _t(en: 'All', fr: 'Tous');
      case ProductFilter.active:
        return _t(en: 'Active', fr: 'Actifs');
      case ProductFilter.expiringSoon:
        return filterExpiringSoon;
      case ProductFilter.expired:
        return filterExpired;
      case ProductFilter.recalled:
        return filterRecalled;
      case ProductFilter.flagged:
        return _t(en: 'Flagged', fr: 'Signalés');
    }
  }

  String get fieldName => _t(en: 'Name', fr: 'Nom');
  String get fieldManufacturer => _t(en: 'Manufacturer', fr: 'Fabricant');
  String get fieldBatch => _t(en: 'Batch', fr: 'Lot');
  String get fieldExpiry => _t(en: 'Expiry', fr: 'Péremption');
  String get fieldRequired => _t(en: 'Required', fr: 'Obligatoire');
  String get pickDate => _t(en: 'Choose a date', fr: 'Choisir une date');
  String get productCodeHelp => _t(en: 'Generated automatically. It can\'t be guessed, so fakes can\'t invent valid codes.', fr: 'Généré automatiquement. Impossible à deviner : les faussaires ne peuvent pas inventer de codes valides.');
  String get lockTag => _t(en: 'Lock tag after writing', fr: 'Verrouiller la puce après écriture');
  String get lockTagHelp => _t(en: 'Makes the tag permanently read-only so nobody can overwrite it. This can\'t be undone.', fr: 'Rend la puce définitivement en lecture seule pour que personne ne puisse la modifier. Irréversible.');
  String get writeTagAndSave => _t(en: 'Write tag and save', fr: 'Écrire la puce et enregistrer');
  String get saveQrOnly => _t(en: 'Save without a tag (QR only)', fr: 'Enregistrer sans puce (QR uniquement)');
  String get saveProduct => _t(en: 'Save product', fr: 'Enregistrer le produit');
  String get saveChanges => _t(en: 'Save changes', fr: 'Enregistrer');
  String get tagWrittenNotSaved => _t(en: 'The tag has been written. Tap "Save product" to finish.', fr: 'La puce est écrite. Touchez « Enregistrer le produit » pour terminer.');
  String get productSaved => _t(en: 'Product registered', fr: 'Produit enregistré');
  String get productUpdated => _t(en: 'Changes saved', fr: 'Modifications enregistrées');
  String get duplicateId => _t(en: 'This code is already registered. Go back and start again to get a new code.', fr: 'Ce code est déjà enregistré. Recommencez pour obtenir un nouveau code.');
  String get saveFailed => _t(en: 'Couldn\'t save. Check your connection and try again.', fr: 'Enregistrement impossible. Vérifiez votre connexion et réessayez.');
  String get saveFailedTagWritten => _t(en: 'The tag is written but the product wasn\'t saved. Check your connection and tap "Save product" again.', fr: 'La puce est écrite mais le produit n\'est pas enregistré. Vérifiez votre connexion et touchez à nouveau « Enregistrer le produit ».');

  String get writeHoldNear => _t(en: 'Hold the tag near your phone', fr: 'Approchez la puce du téléphone');
  String get writeKeepStill => _t(en: 'Keep it still until you see a tick.', fr: 'Ne bougez pas jusqu\'à l\'affichage de la coche.');
  String get writeLockNote => _t(en: 'The tag will be locked permanently after writing.', fr: 'La puce sera verrouillée définitivement après l\'écriture.');
  String get writeSuccess => _t(en: 'Tag written', fr: 'Puce écrite');
  String get writeFailed => _t(en: 'Couldn\'t write the tag', fr: 'Échec de l\'écriture');
  String get writeAnotherTag => _t(en: 'Write to another tag', fr: 'Écrire une autre puce');

  String get activity => _t(en: 'Activity', fr: 'Activité');
  String get distinctPhones => _t(en: 'Different phones', fr: 'Téléphones différents');
  String get lastChecked => _t(en: 'Last checked', fr: 'Dernière vérification');
  String get registered => _t(en: 'Registered', fr: 'Enregistré le');
  String get registeredBy => _t(en: 'Registered by', fr: 'Enregistré par');
  String get qrCode => _t(en: 'QR code', fr: 'QR code');
  String get qrCodeHelp => _t(en: 'Print this on the pack, with the code under it, as a backup for phones without NFC.', fr: 'Imprimez-le sur la boîte, avec le code en dessous, pour les téléphones sans NFC.');
  String get productGone => _t(en: 'This product has been deleted', fr: 'Ce produit a été supprimé');
  String cloneWarning(int phones) => _t(
        en: 'Scanned on $phones different phones (limit $kMaxDevicesBeforeFlag). The tag may have been copied. Check stock, then clear the flag.',
        fr: 'Scanné sur $phones téléphones différents (limite $kMaxDevicesBeforeFlag). La puce a peut-être été copiée. Vérifiez le stock, puis levez le signalement.',
      );
  String get clearFlag => _t(en: 'Clear flag', fr: 'Lever le signalement');
  String get clearFlagTitle => _t(en: 'Clear the copy flag?', fr: 'Lever le signalement ?');
  String get clearFlagBody => _t(en: 'This resets the list of phones that scanned this pack. Only do this once you\'ve checked the stock is genuine.', fr: 'Cela réinitialise la liste des téléphones ayant scanné cette boîte. Ne le faites qu\'après avoir vérifié le stock.');
  String get flagCleared => _t(en: 'Flag cleared', fr: 'Signalement levé');
  String get recallProduct => _t(en: 'Recall product', fr: 'Rappeler le produit');
  String get recallBody => _t(en: 'Everyone who scans this pack will be told not to use it.', fr: 'Toute personne scannant cette boîte sera avertie de ne pas l\'utiliser.');
  String get recallReasonField => _t(en: 'Reason (shown to the public)', fr: 'Motif (visible par le public)');
  String get recallDone => _t(en: 'Product recalled', fr: 'Produit rappelé');
  String get recalledBanner => _t(en: 'This product is recalled.', fr: 'Ce produit est rappelé.');
  String get cancelRecall => _t(en: 'Cancel recall', fr: 'Annuler le rappel');
  String get cancelRecallTitle => _t(en: 'Cancel the recall?', fr: 'Annuler le rappel ?');
  String get cancelRecallBody => _t(en: 'Scans will show this pack as genuine again.', fr: 'Les scans afficheront de nouveau cette boîte comme authentique.');
  String get recallCancelled => _t(en: 'Recall cancelled', fr: 'Rappel annulé');
  String get deleteTitle => _t(en: 'Delete product?', fr: 'Supprimer le produit ?');
  String deleteBody(String name) => _t(
        en: '"$name" will be removed, and its tags will show as not registered. To stop a product being used, recall it instead.',
        fr: '« $name » sera supprimé et ses puces apparaîtront comme non enregistrées. Pour empêcher son utilisation, rappelez-le plutôt.',
      );
  String get productDeleted => _t(en: 'Product deleted', fr: 'Produit supprimé');
}
