import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';

/// A text page made of titled paragraphs, readable offline.
class InfoPageScreen extends StatelessWidget {
  final String title;
  final List<(String title, String text)> sections;

  const InfoPageScreen._(this.title, this.sections);

  static const terms = InfoPageScreen._('Conditions d’utilisation', [
    (
      'Objet de l’application',
      'Smart Budget est un outil personnel de suivi : portefeuilles, dépenses, revenus, épargne, dettes et prêts. L’application n’est ni une banque ni un service de paiement : elle ne déplace jamais d’argent réel.',
    ),
    (
      'Vos informations',
      'Les soldes et statistiques sont calculés à partir des opérations que vous saisissez. Vérifiez-les avant de prendre une décision importante.',
    ),
    (
      'Conseils',
      'Le conseil du jour et le bilan financier sont des repères calculés automatiquement. Ils ne remplacent pas l’avis d’un professionnel.',
    ),
    (
      'Votre responsabilité',
      'Gardez votre code PIN secret et créez régulièrement une sauvegarde. Un code PIN oublié ne peut pas être récupéré, et des données effacées sans sauvegarde sont perdues.',
    ),
  ]);

  static const privacy = InfoPageScreen._('Politique de confidentialité', [
    (
      'Données conservées sur votre appareil',
      'Vos opérations, portefeuilles, objectifs et dossiers sont enregistrés uniquement dans l’espace privé de l’application, sur ce téléphone. Il n’y a ni compte, ni publicité, ni mesure d’audience.',
    ),
    (
      'Aucun envoi sur Internet',
      'Smart Budget n’envoie pas vos données sur Internet. La sauvegarde automatique d’Android vers le compte Google est désactivée pour l’application.',
    ),
    (
      'Code PIN',
      'Le code PIN n’est jamais enregistré en clair. Il protège l’accès à l’application, mais ne chiffre pas les fichiers que vous exportez.',
    ),
    (
      'Exports et sauvegardes',
      'Les fichiers PDF, Excel, CSV et les sauvegardes manuelles contiennent vos données financières en clair. Vous choisissez où les enregistrer et avec qui les partager.',
    ),
    (
      'Notifications',
      'Les rappels sont créés sur votre téléphone. Ceux des dettes et prêts affichent le nom de la personne concernée ; vous pouvez les désactiver dans Préférences.',
    ),
    (
      'Suppression',
      'Désinstaller l’application ou effacer ses données dans Android supprime toutes les informations qu’elle contient. Les fichiers que vous avez exportés restent là où vous les avez enregistrés.',
    ),
  ]);

  static const help = InfoPageScreen._('Assistance', [
    (
      'J’ai oublié mon code PIN',
      'Il ne peut pas être récupéré. Il faut effacer les données de l’application dans les réglages Android, choisir un nouveau code, puis restaurer votre dernière sauvegarde manuelle. Sans sauvegarde, les données sont perdues.',
    ),
    (
      'Changer de téléphone',
      'Sur l’ancien téléphone, ouvrez Paramètres > Sauvegarde et restauration et créez une sauvegarde. Copiez le fichier sur le nouveau téléphone, puis restaurez-le depuis le même écran.',
    ),
    (
      'Le solde d’un portefeuille semble faux',
      'Ouvrez Paramètres > Gestion financière > Portefeuilles, puis le portefeuille : son historique montre toutes les opérations qui composent le solde.',
    ),
    (
      'Je ne reçois pas de notification',
      'Vérifiez Paramètres > Préférences. Si Android bloque les notifications, un bouton « Autoriser » s’affiche.',
    ),
    (
      'Une épargne ou un remboursement ne change pas mon solde',
      'Le choix d’un portefeuille est facultatif pour ces opérations. Sans portefeuille, l’opération est suivie sans modifier de solde.',
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.palette.text,
          ),
        ),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sections[index].$1,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.palette.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sections[index].$2,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: context.palette.bodyText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
