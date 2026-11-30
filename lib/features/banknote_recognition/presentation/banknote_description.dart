import '../../../shared/i18n/generated/app_localizations.dart';
import '../domain/banknote_recognition.dart';

String describeBanknote(AppLocalizations l10n, BanknoteRecognition result) =>
    switch (result.status) {
      BanknoteStatus.paused => l10n.banknoteEvalPaused,
      BanknoteStatus.multipleNotes => l10n.banknoteEvalMultiple,
      BanknoteStatus.noNote => l10n.banknoteEvalWaiting,
      BanknoteStatus.stabilizing => l10n.banknoteEvalUnclear,
      BanknoteStatus.recognized => switch (result.detection?.denomination) {
        BanknoteDenomination.vnd1000 => l10n.banknoteEvalVnd1000,
        BanknoteDenomination.vnd2000 => l10n.banknoteEvalVnd2000,
        BanknoteDenomination.vnd5000 => l10n.banknoteEvalVnd5000,
        BanknoteDenomination.vnd10000 => l10n.banknoteEvalVnd10000,
        BanknoteDenomination.vnd20000 => l10n.banknoteEvalVnd20000,
        BanknoteDenomination.vnd50000 => l10n.banknoteEvalVnd50000,
        BanknoteDenomination.vnd100000 => l10n.banknoteEvalVnd100000,
        BanknoteDenomination.vnd200000 => l10n.banknoteEvalVnd200000,
        BanknoteDenomination.vnd500000 => l10n.banknoteEvalVnd500000,
        null => l10n.banknoteEvalUnclear,
      },
    };
