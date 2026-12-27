# Smart Budget

Application mobile de gestion budgétaire personnelle, développée avec **Flutter et Dart**. Smart Budget aide l'utilisateur à suivre ses revenus, ses dépenses, ses portefeuilles, son épargne, ses dettes et ses prêts dans une application pensée pour fonctionner **hors ligne**, sans création de compte.

> **État du projet :** développement actif de la version 1.0.0.  
> **Langue de l'interface :** français.  
> **Devise de référence :** FCFA.  
> **Priorité de plateforme :** Android.

---

## Sommaire

- [1. Vision et périmètre](#1-vision-et-périmètre)
- [2. Principes produit et règles générales](#2-principes-produit-et-règles-générales)
- [3. Fonctionnalités disponibles](#3-fonctionnalités-disponibles)
- [4. Fonctionnalités présentes mais à terminer](#4-fonctionnalités-présentes-mais-à-terminer)
- [5. Bugs et vérifications reportés](#5-bugs-et-vérifications-reportés)
- [6. Fonctionnalités décidées pour les versions futures](#6-fonctionnalités-décidées-pour-les-versions-futures)
- [7. Conception UI et identité visuelle](#7-conception-ui-et-identité-visuelle)
- [8. Architecture technique](#8-architecture-technique)
- [9. Modèle de données](#9-modèle-de-données)
- [10. Navigation et écrans](#10-navigation-et-écrans)
- [11. Environnement de développement](#11-environnement-de-développement)
- [12. Tests et validation](#12-tests-et-validation)
- [13. État du dépôt Git](#13-état-du-dépôt-git)
- [14. Règles de contribution au projet](#14-règles-de-contribution-au-projet)

---

## 1. Vision et périmètre

Smart Budget est un gestionnaire de budget personnel intelligent et adaptatif. Son objectif est de donner une vue claire de la situation financière de l'utilisateur, en s'appuyant sur les opérations réellement enregistrées.

### Principes retenus pour la version 1

- Application **Offline First** : les données financières sont stockées localement sur l'appareil.
- Aucun compte, inscription ou connexion en ligne n'est requis pour utiliser la première version.
- Interface française uniquement pour la première version.
- FCFA comme devise de référence dans l'application.
- Un PIN personnel à 4 chiffres protège l'accès à l'application.
- L'utilisateur peut accéder à l'accueil même s'il n'a pas encore configuré son budget mensuel.
- Le budget mensuel initial est de **0 FCFA**.
- Les fonctionnalités déjà opérationnelles ne doivent pas être redessinées ou réécrites sans nécessité.
- Les évolutions doivent préserver l'historique et la cohérence des opérations financières.

### Hors périmètre de la première version

La première version doit rester concentrée sur les cinq espaces principaux validés : Accueil, Activités, Statistiques, Épargne et Paramètres. Les ajouts qui alourdiraient le MVP sont reportés aux mises à jour futures.

---

## 2. Principes produit et règles générales

### 2.1 Les opérations sont la source de vérité

Les soldes et les statistiques sont calculés à partir des opérations enregistrées. Un solde de portefeuille n'est pas une valeur indépendante modifiée arbitrairement.

- Le solde global est calculé à partir des soldes des portefeuilles.
- Le solde d'un portefeuille est calculé à partir de ses mouvements.
- Un solde initial de portefeuille est enregistré comme une opération de type `initial_balance`.
- Les revenus, dépenses et transferts liés à l'épargne ou aux remboursements sont représentés par des mouvements financiers.
- Les montants sont stockés en nombres entiers, en FCFA. Une catégorie est conservée comme texte dans chaque transaction afin que l'historique reste lisible même si la catégorie est supprimée ultérieurement.

### 2.2 Protection et conservation de l'historique

- Les opérations déjà enregistrées ne doivent pas disparaître lorsqu'un dossier ou un objectif est supprimé.
- Les suppressions sensibles doivent être précédées d'une confirmation.
- Les actions qui le nécessitent demandent le PIN actuel.
- Les opérations liées à un portefeuille doivent rester cohérentes avec son solde.
- Les données d'un dossier supprimé ne doivent pas laisser de références cassées dans l'historique des portefeuilles.

### 2.3 Portefeuille facultatif pour certaines opérations

Certaines opérations peuvent être suivies sans mouvement dans un portefeuille : l'utilisateur peut ainsi conserver l'historique et mettre à jour le montant restant d'une dette ou d'un prêt, sans modifier le solde d'un portefeuille.

---

## 3. Fonctionnalités disponibles

Cette section décrit les modules présents dans la branche de développement et les comportements validés au cours du développement. La présence d'un écran ne signifie pas nécessairement que toutes ses options secondaires sont terminées ; les éléments incomplets sont signalés plus bas.

### 3.1 Accueil

L'accueil rassemble les informations financières principales sous forme de cartes compactes, avec défilement vertical.

Fonctionnalités et éléments prévus dans l'accueil actuel :

- Affichage du solde global calculé à partir des portefeuilles.
- Possibilité de masquer ou d'afficher le montant du solde.
- Accès à la liste des portefeuilles depuis la zone du solde.
- Raccourcis vers l'ajout d'une dépense et l'ajout d'un revenu.
- Carte du budget mensuel : budget défini, dépenses et montant restant.
- Le montant restant ne descend pas sous zéro : en cas de dépassement, l'accueil affiche un message indiquant le montant du dépassement.
- Conseil du jour / recommandation de dépense quotidienne.
- Résumé de l'épargne et accès aux objectifs.
- Totaux restant à rembourser et à recevoir, sur les dossiers ouverts.
- Affichage des **trois transactions les plus récentes**. Le signe affiché suit l'effet de l'opération sur le portefeuille, comme dans Activités.
- Les données affichées doivent provenir de la base locale ; aucune donnée financière fictive ne doit être utilisée.

L'accueil reste accessible lorsque le budget mensuel n'a pas encore été configuré.

### 3.2 Revenus et dépenses

Les formulaires d'ajout de revenu et de dépense sont présents.

**Revenu :**
- Montant obligatoire et strictement positif.
- Portefeuille destinataire.
- Description facultative.
- Date du jour par défaut, avec possibilité d'utiliser une autre date.
- Enregistrement dans l'historique des transactions.

**Dépense :**
- Montant obligatoire et strictement positif.
- Portefeuille débité.
- Catégorie de dépense.
- Description facultative.
- Date du jour par défaut, avec possibilité d'utiliser une autre date.
- Enregistrement dans l'historique des transactions.

Les mouvements enregistrés alimentent les soldes, l'accueil et les statistiques.

### 3.3 Activités et historique

- Liste des transactions enregistrées.
- Affichage du type d'opération, du montant, de la date et des informations associées.
- Affichage du portefeuille associé dans le détail d'une activité.
- Filtres par période, dont une période personnalisée.
- Les catégories enregistrées sont réutilisables dans les prochaines dépenses.
- Les catégories les plus utilisées sont proposées en premier ; toutes les catégories restent accessibles.

### 3.4 Portefeuilles

Types de portefeuilles proposés :

- Espèces
- Banque
- Mobile Money
- Autre

Pour le type **Autre**, l'utilisateur peut saisir un libellé personnalisé.

Fonctionnalités présentes :

- Création d'un portefeuille avec nom, type et solde initial.
- Le solde initial est enregistré comme un mouvement financier.
- Consultation de la liste des portefeuilles et de leurs soldes calculés.
- Consultation du détail d'un portefeuille et de son historique complet (5 opérations affichées, puis la suite à la demande).
- Modification du nom et du type.
- Suppression protégée par confirmation et PIN.
- La suppression d'un portefeuille ayant un historique financier est bloquée afin de protéger les opérations existantes.

Le solde global de l'accueil doit toujours refléter la somme des soldes des portefeuilles.

### 3.5 Épargne et objectifs

Le module Épargne permet de créer et suivre des objectifs.

Fonctionnalités disponibles dans le code :

- Création d'un objectif avec nom, montant cible et échéance éventuelle. La carte indique le montant à épargner chaque mois pour y arriver, ou le retard.
- Ajout de versements et de retraits.
- Historique des mouvements d'épargne.
- Calcul du montant épargné et de la progression de chaque objectif.
- Évolution de l'épargne calculée à partir des mouvements réels.
- Modification d'un objectif existant.
- Clôture d'un objectif atteint.
- Lors de la clôture, possibilité de transférer le montant vers un portefeuille ou de ne pas effectuer de transfert.
- Suppression d'un objectif depuis sa modification, avec confirmation et validation du PIN.
- Lors de la suppression, l'utilisateur peut choisir un portefeuille destinataire du montant restant ou laisser le choix vide pour supprimer sans transfert.
- L'historique propre à l'objectif supprimé est supprimé ; les mouvements déjà inscrits dans les portefeuilles sont conservés.

Pour les versements et retraits, le choix d'un portefeuille est facultatif lorsque le parcours le propose. Un mouvement sans portefeuille ne doit pas modifier le solde des portefeuilles.

### 3.6 Dettes et prêts

Le module comporte deux catégories principales :

- **À rembourser** : sommes que l'utilisateur doit à d'autres personnes.
- **À recevoir** : sommes que d'autres personnes doivent à l'utilisateur.

Fonctionnalités présentes dans le module :

- Création de plusieurs dossiers, y compris plusieurs dossiers pour une même personne.
- Enregistrement du nom de la personne, du montant initial, du type, de la description et de l'échéance éventuelle.
- Consultation de la liste des dossiers.
- Consultation du détail d'un dossier.
- Enregistrement de remboursements ou de paiements reçus.
- Remboursements partiels autorisés.
- Calcul automatique du montant restant à partir du montant initial et des opérations enregistrées.
- Historique des remboursements et paiements reçus.
- Possibilité d'associer un mouvement à un portefeuille ou de l'enregistrer sans portefeuille.
- Actualisation des rappels après création d'un dossier ou enregistrement d'un remboursement/paiement.
- Statut de retard lorsque l'échéance est dépassée et qu'un montant reste dû.
- Conservation des mouvements de portefeuille déjà effectués lorsqu'un dossier est supprimé.
- Annulation d'un remboursement/paiement avec mouvement inverse lorsque l'opération initiale était liée à un portefeuille.

Règles fonctionnelles retenues pour le module :

- Un remboursement partiel ne clôture pas automatiquement un dossier tant qu'un montant reste dû.
- Plusieurs dossiers peuvent appartenir à la même personne.
- La suppression d'un dossier demande une confirmation et le PIN actuel.
- La suppression d'un dossier supprime son historique de remboursements propre au dossier, mais conserve les mouvements déjà publiés dans les portefeuilles.
- L'annulation d'un remboursement demande une confirmation et le PIN ; si un portefeuille avait été utilisé, son solde est rétabli par un mouvement inverse.
- La modification du montant initial ne doit jamais le rendre inférieur au total déjà remboursé ou reçu.
- La clôture ou l'abandon d'un dossier nécessite un motif et le PIN ; cette action ne doit pas créer de mouvement de portefeuille.
- Les dossiers terminés ou abandonnés doivent être consultables dans les archives.
- La recherche doit permettre de retrouver une personne et les filtres doivent distinguer les dossiers en cours, en retard, terminés et abandonnés.
- Le type d'un dossier (dette ou prêt) ne peut plus être modifié dès qu'un remboursement a été enregistré, même annulé.

La modification, l'annulation d'un remboursement, l'abandon et la suppression sont accessibles depuis le détail d'un dossier ; la recherche et les filtres depuis la liste. Ces parcours sont couverts par des tests automatisés et validés sur le Samsung Galaxy S23.

Rappels et notifications :

- Rappels locaux associés aux échéances.
- Le comportement retenu prévoit des rappels configurables avant l'échéance et le jour même.
- Le rappel de retard commence le lendemain de l'échéance, à 9 h. Il est programmé sur six jours, puis chaque jour dès que l'application est rouverte.
- Les notifications doivent être activées par défaut, avec la possibilité de modifier les préférences par la suite.

### 3.7 Statistiques

Le module Statistiques exploite les transactions locales et les périodes sélectionnées.

Éléments présents :

- Résumé des revenus et dépenses de la période.
- Solde/épargne disponible dans le résumé.
- Répartition des dépenses par catégorie.
- Graphique circulaire interactif par catégorie.
- Comparaison des revenus et dépenses selon la période.
- Filtres temporels.
- Bilan financier intelligent : quatre remarques au plus, calculées sur l'appareil par des règles simples (solde de la période, comparaison à durée égale avec la période précédente, catégorie dominante, plafonds, dettes et objectifs en retard). Les alertes passent en premier.
- Données calculées à partir des opérations réelles.
- Les statistiques de revenus et dépenses incluent uniquement les opérations de type revenu et dépense ; les soldes initiaux, transferts d'épargne et mouvements de dettes/prêts sont exclus de cette comparaison.
- La borne de fin d'une période statistique est exclusive.
- Les segments et barres comparables doivent conserver une épaisseur uniforme, sans donner une épaisseur différente à la catégorie ayant la valeur la plus élevée.

La période personnalisée se choisit dans un seul calendrier et s'affiche sous le sélecteur.

### 3.8 Paramètres

L'écran principal Paramètres conserve six sections :

1. Sécurité
2. Préférences
3. Gestion financière
4. Sauvegarde et restauration
5. Exportation des données
6. À propos

Les écrans et leur présentation sont déjà en place. Le principe retenu est de rendre fonctionnelles les options manquantes sans refaire le design ni toucher inutilement aux fonctions déjà opérationnelles.

**Sécurité**
- Création du PIN lors de la première utilisation.
- Demande du PIN à l'ouverture de l'application.
- Modification du PIN.
- Stockage sécurisé des éléments de vérification du PIN.
- Délai de verrouillage au choix : immédiat (dès la sortie de l'application), 30 secondes, 1 minute (par défaut) ou 5 minutes. En mode immédiat, l'application se verrouille aussi après 1 minute sans utilisation.
- Le verrouillage masque l'écran en cours sans le détruire : une saisie commencée est retrouvée après le PIN.
- La biométrie est reportée après la V1 ; son option est masquée.
- Aucun compteur de tentatives erronées ni verrouillage temporaire après plusieurs erreurs dans la version 1.

**Préférences**
- Thème système clair/sombre par défaut.
- Choix manuel du thème clair ou sombre.
- Les notifications utilisent la base complète des fuseaux horaires : la base réduite ne contient pas `Africa/Bamako` et bloquait leur initialisation.
- Notifications : un réglage général, un pour le budget (dépassement du budget mensuel ou d'un plafond) et un pour les échéances des dettes et prêts. Un message signale un blocage par Android.
- Le français est la seule langue de la V1.
- Les préférences sont propres à l'appareil : elles ne font pas partie des sauvegardes.

**Gestion financière**
- Accès aux portefeuilles.
- Accès au budget mensuel.
- Gestion des catégories, plafonds mensuels par catégorie et choix du renouvellement du budget.

---

## 4. Fonctionnalités présentes mais à terminer

Les écrans correspondants existent, mais certaines actions ne sont pas encore reliées à une logique fonctionnelle complète dans la branche documentée.

| Fonctionnalité | État constaté / travail restant |
|---|---|
| Sauvegarde manuelle | Fonctionnelle et validée sur le Samsung Galaxy S23 : copie cohérente de la base SQLite via `VACUUM INTO`, puis enregistrement du fichier `.sqlite` à l'emplacement choisi. |
| Restauration | Fonctionnelle et validée sur le Samsung Galaxy S23 : sélection d'un fichier SQLite, validation de son intégrité, de son schéma et de ses relations, confirmation, remplacement réversible de la base et fermeture de l'application. Le PIN reste inchangé. |
| Sauvegarde automatique hebdomadaire | Après déverrouillage du PIN, une copie SQLite locale est créée si la dernière sauvegarde hebdomadaire réussie remonte à au moins 7 jours. Les quatre copies automatiques les plus récentes sont conservées dans le stockage privé de l'application ; les sauvegardes manuelles ne sont jamais supprimées. L'écran Sauvegarde et restauration affiche la date et l'heure de la dernière copie automatique détectée, ou indique qu'aucune copie n'est disponible. Chaque copie peut être restaurée depuis cet écran. |
| Export PDF | Génération d'un rapport PDF multipage avec les opérations, les portefeuilles, les totaux de revenus et de dépenses ; partage ou enregistrement via le sélecteur natif Android. Police Inter intégrée et types d'opérations en français. Validé sur le Samsung Galaxy S23. |
| Export Excel (XLSX) | Classeur généré localement avec trois feuilles : transactions, portefeuilles avec leurs soldes, dépenses par catégorie. L'utilisateur choisit l'emplacement. Validé sur le Samsung Galaxy S23. |
| Export CSV | Toutes les transactions, en UTF-8 avec séparateur point-virgule pour Excel en français. Les sorties d'argent sont négatives : la somme des montants d'un portefeuille égale son solde. Validé sur le Samsung Galaxy S23. |
| Gestion des catégories depuis Paramètres | Ajout, renommage et suppression. Renommer met aussi à jour les dépenses passées ; supprimer conserve leur nom. Les catégories par défaut ne peuvent pas être supprimées. Validé sur le Samsung Galaxy S23. |
| Limites par catégorie | Plafond mensuel facultatif par catégorie, avec suivi du mois. Un dépassement déclenche un avertissement dans le formulaire de dépense, sans bloquer l'enregistrement. Validé sur le Samsung Galaxy S23. |
| Renouvellement du budget | Choix entre reconduire le même montant (par défaut) et repartir à 0 chaque mois. Le budget du mois en cours est conservé lors du changement. Validé sur le Samsung Galaxy S23. |
| Préférences persistantes | Thème, délai de verrouillage et notifications enregistrés sur l'appareil. Validé sur le Samsung Galaxy S23. |
| Biométrie et délai de verrouillage | Délai de verrouillage appliqué et conservé, validé sur le Samsung Galaxy S23. Biométrie reportée après la V1. |
| Conditions, confidentialité et assistance | Pages consultables hors ligne depuis À propos. Aucun contact d'assistance n'est affiché, par choix. Validé sur le Samsung Galaxy S23. |

### 4.1 Sauvegarde et restauration : décisions retenues

La sauvegarde doit respecter les choix produit suivants :

- Fonctionnement local, sans compte et sans service cloud.
- Sauvegarde manuelle déclenchée par l'utilisateur ; une première implémentation utilise `VACUUM INTO` pour produire une copie SQLite cohérente, puis `file_picker` pour laisser l'utilisateur choisir le nom et l'emplacement du fichier `.sqlite`.
- Sauvegarde automatique chaque semaine, vérifiée après le déverrouillage du PIN et exécutée à l'ouverture de l'application lorsqu'une sauvegarde hebdomadaire est due. La date de la dernière sauvegarde réussie est conservée dans un petit fichier privé ; une copie SQLite est créée avec `VACUUM INTO`.
- Les sauvegardes automatiques sont conservées dans le sous-dossier privé `weekly_backups` du répertoire documents de l'application. Seules les quatre plus récentes sont conservées ; les fichiers de sauvegarde manuelle choisis par l'utilisateur ne sont jamais touchés.
- L'écran Sauvegarde et restauration lit la date de la dernière sauvegarde réussie depuis le marqueur privé et vérifie qu'au moins un fichier de sauvegarde automatique non vide est présent avant d'afficher cette date. En cas d'absence ou d'erreur de lecture, un état explicite est affiché.
- Une erreur de sauvegarde automatique n'empêche jamais l'ouverture ni l'utilisation de l'application.
- Restauration à partir d'un fichier de sauvegarde sélectionné par l'utilisateur, ou d'une copie automatique listée dans l'écran. Désinstaller l'application efface les copies automatiques, pas les sauvegardes manuelles enregistrées ailleurs.
- La restauration doit protéger la cohérence de la base et demander une confirmation avant de remplacer les données courantes.
- La sauvegarde manuelle crée un fichier temporaire dans le répertoire temporaire de l'application, vérifie qu'il n'est pas vide, puis attend (`await`) la fin du sélecteur de fichiers avant de supprimer le fichier temporaire, y compris après une annulation.
- La sauvegarde manuelle a été testée avec succès sur le Samsung Galaxy S23.
- La restauration copie d'abord le fichier sélectionné dans le stockage privé de l'application, puis vérifie l'intégrité SQLite, la version du schéma, la présence des tables attendues et les clés étrangères avant toute modification des données courantes. Une sauvegarde d'un schéma antérieur est migrée sur cette copie ; une version plus récente que l'application est refusée.
- Après confirmation, la connexion Drift est fermée et le fichier actuel est conservé temporairement sous un nom de retour arrière. Le fichier validé le remplace ; en cas d'échec, le fichier précédent est remis en place et l'application demande à être relancée. Si elle est arrêtée pendant le remplacement, l'ancienne base est récupérée au démarrage suivant (`core/database/database_file.dart`).
- Après une restauration réussie, l'application demande sa fermeture afin que la base restaurée soit rouverte proprement au prochain lancement. Le PIN reste dans le stockage sécurisé et n'est pas remplacé.
- La restauration a été testée avec succès sur le Samsung Galaxy S23 : les données restaurées ont été vérifiées et l'utilisateur a confirmé que tout fonctionnait correctement.
- Le PIN est conservé séparément dans le stockage sécurisé ; une sauvegarde de la base financière ne doit pas écraser le PIN.

Drift garde une connexion ouverte sur une base SQLite partagée par les différents modules. La restauration ferme cette connexion avant le remplacement du fichier et impose la fermeture de l'application pour éviter que des services ou des écrans conservent l'ancienne connexion. Les erreurs d'initialisation des notifications ne doivent jamais empêcher l'application de démarrer.

**Synchronisation du code généré Drift :** le fichier `app_database.g.dart` a été restauré et synchronisé avec les sept tables déclarées dans `@DriftDatabase`. L'analyse statique a ensuite été validée sans erreur. L'avertissement lié à une assertion non nécessaire dans `backup_screen.dart` a également été corrigé. La restauration sur appareil physique reste à tester.

### 4.2 Exportation

Les formats affichés et décidés sont :

- PDF : rapport multipage lisible et imprimable, contenant toutes les opérations triées de la plus récente à la plus ancienne, les dates, les descriptions/catégories, les portefeuilles associés et les totaux des revenus, dépenses et leur différence.
- XLSX : analyse des données dans un tableur.
- CSV : transfert des transactions.

Les fichiers exportés doivent être enregistrés sur l'appareil afin que l'utilisateur puisse ensuite les partager ou les déplacer. Le PDF est généré localement à partir de la base Drift et transmis à la feuille de partage/impression native ; aucune donnée n'est envoyée à un service distant.

---

## 5. Bugs et vérifications reportés

Les anomalies reportées pendant le développement ont été traitées lors de la stabilisation de la version 1.

| Élément | Cause et correction |
|---|---|
| Annulation d'un ajout d'épargne ou d'un remboursement | L'erreur `_dependents.isEmpty` venait de champs détruits pendant la fermeture de la fenêtre. Chaque fenêtre gère maintenant ses propres champs et indique pourquoi un montant est refusé. |
| Filtre de dates personnalisé des statistiques | Un seul calendrier permet de choisir le début et la fin ; la période choisie est affichée sous le sélecteur. |
| Calendriers en anglais | Les calendriers et textes système de l'application sont en français. |

Ces corrections sont couvertes par des tests automatisés et validées sur le Samsung Galaxy S23. Une nouvelle correction ne doit pas introduire de régression dans les parcours déjà validés.

---

## 6. Fonctionnalités décidées pour les versions futures

Les décisions suivantes ont explicitement été reportées après le MVP afin de garder la première version concentrée.

### 6.1 Personnalisation de l'accueil

La personnalisation du tableau de bord (choix, organisation ou personnalisation des éléments affichés) est reportée à une mise à jour future. La première version conserve la composition validée de l'accueil.

### 6.2 Widget Android

Le widget Android sur l'écran d'accueil du téléphone est exclu de la version 1 et reporté à une version ultérieure.

### 6.3 Idées non confirmées comme engagements

La synchronisation en ligne a été évoquée comme une possibilité future, mais n'a pas été validée comme fonctionnalité ferme d'une version donnée. Elle ne fait pas partie du MVP hors ligne et ne doit pas être développée sans nouvelle décision produit.

Aucune date de livraison ni numéro de version précis n'a été fixé pour ces évolutions futures.

---

## 7. Conception UI et identité visuelle

### 7.1 Direction artistique

- Style moderne, minimaliste et lisible.
- Référence visuelle Material Design 3.
- Interface structurée en cartes compactes.
- Navigation principale fixe en bas avec cinq onglets.
- Défilement vertical pour les écrans riches en informations.
- Icônes simples et cohérentes avec la fonction.
- Cartes aux coins arrondis, bordures discrètes et ombres légères.
- Les écrans Paramètres déjà conçus doivent conserver leur apparence ; le travail porte sur les actions non fonctionnelles.

### 7.2 Palette principale

Les couleurs centrales sont définies dans `lib/app/theme/app_colors.dart`.

| Rôle | Couleur | Code |
|---|---|---|
| Bleu principal | ■ Bleu | `#2563EB` |
| Bleu foncé | ■ Bleu foncé | `#1E3A8A` |
| Fond clair | ■ Gris bleuté très clair | `#F8FAFC` |
| Surface blanche | ■ Blanc | `#FFFFFF` |
| Texte principal | ■ Bleu-noir | `#172033` |
| Valeur positive | ■ Vert | `#16A34A` |
| Alerte / erreur | ■ Rouge | `#DC2626` |

Couleurs complémentaires relevées dans les écrans :

| Usage | Code |
|---|---|
| Texte secondaire | `#64748B` |
| Texte discret / chevrons | `#94A3B8` |
| Texte descriptif | `#475569` |
| Fond bleu très clair des icônes et encarts | `#EFF6FF` |
| Bordure bleue légère | `#BFDBFE` |
| Bordure neutre des cartes | `#D8E1ED` |
| Fond sombre | `#0F172A` |
| Surface sombre | `#1E293B` |

Les couleurs ci-dessus documentent les valeurs réellement relevées dans le thème et les écrans. Les composants peuvent utiliser des variantes locales lorsqu'un état particulier le nécessite.

### 7.3 Typographie

La famille typographique de l'application est **Inter**.

Fichiers installés dans `assets/fonts/` :

| Fichier | Graisse | Poids Flutter |
|---|---|---:|
| `Inter-Regular.ttf` | Regular | 400 |
| `Inter-Medium.ttf` | Medium | 500 |
| `Inter-SemiBold.ttf` | SemiBold | 600 |
| `Inter-Bold.ttf` | Bold | 700 |

La famille Inter est configurée dans les thèmes clair et sombre.

### 7.4 Échelle typographique de référence

Valeurs définies dans `lib/app/theme/app_text_styles.dart` :

| Style | Taille | Graisse |
|---|---:|---|
| `headingLarge` | 24 px | Bold (700) |
| `headingMedium` | 20 px | SemiBold (600) |
| `title` | 16 px | SemiBold (600) |
| `body` | 14 px | Regular (400) |
| `caption` | 12 px | Regular (400) |

Les écrans utilisent également des tailles locales de 11 à 16 px pour les libellés, badges de format, descriptions et métadonnées.

### 7.5 Composants et dimensions récurrentes

Valeurs observées dans les écrans actuels :

- Cartes principales : rayon généralement de 18 px.
- Conteneurs d'icônes : environ 46 × 46 px, rayon de 13 px.
- Padding courant des cartes : 16 px.
- Padding courant des pages : 20 px.
- Bordures fines, généralement `#D8E1ED`.
- Ombres discrètes, avec faible opacité.
- AppBar claire sans élévation, alignée à gauche.
- Boutons et contrôles utilisant le bleu principal.

Ces valeurs constituent les repères du design existant ; elles ne doivent pas être changées dans le cadre d'une simple correction fonctionnelle.

### 7.6 Thèmes

- Thème système clair/sombre comme comportement par défaut.
- Thème clair : fond `#F8FAFC), surfaces blanches, texte `#172033`.
- Thème sombre : fond `#0F172A), surfaces `#1E293B`.
- Bleu principal `#2563EB` conservé comme couleur d'accent ; en thème sombre, les textes et icônes bleus utilisent `#60A5FA` pour rester lisibles.
- Les couleurs qui changent avec le thème sont définies dans `app_palette.dart` et lues par `context.palette`.

---

## 8. Architecture technique

### 8.1 Stack

| Domaine | Technologie |
|---|---|
| Framework | Flutter |
| Langage | Dart |
| UI | Material 3 via `material_ui` |
| Navigation | GoRouter |
| Base locale | SQLite via Drift |
| Stockage sécurisé | flutter_secure_storage |
| Dérivation du hash PIN | cryptography (PBKDF2 / HMAC-SHA256) |
| Notifications locales | flutter_local_notifications |
| Fuseaux horaires | flutter_timezone et timezone |
| Chemins et fichiers | path et path_provider |
| Sélection et enregistrement de fichiers | file_picker |
| Génération de rapports PDF | pdf |
| Partage et impression PDF natifs | printing |
| Compression des classeurs Excel | archive |
| Tests | flutter_test |
| Génération Drift | drift_dev et build_runner |

Riverpod est présent dans les dépendances du projet ; les écrans et services existants doivent être consultés avant d'introduire ou de généraliser un modèle de gestion d'état.

### 8.2 Organisation des dossiers

```text
lib/
├── main.dart
├── app/                    application, routeur et thème
├── core/                   code sans écran, n'importe jamais features/
│   ├── database/
│   │   ├── app_database.dart
│   │   ├── tables/
│   │   └── services/
│   ├── notifications/
│   ├── preferences/
│   └── utils/              formats, saisie des montants, classeurs Excel
├── shared/
│   └── widgets/            widgets utilisés par plusieurs fonctionnalités
└── features/
    ├── home/               accueil et ses cartes
    ├── activities/         historique, formulaires de dépense et de revenu
    ├── statistics/         statistiques et graphiques
    ├── savings/            objectifs d'épargne
    ├── debts_loans/        dettes, prêts et remboursements
    ├── wallets/            portefeuilles
    ├── budget/             budget mensuel, catégories et limites
    ├── security/           PIN et verrouillage
    ├── backup/             sauvegarde et export
    └── settings/           menus, préférences et pages d'information
```

Règles de rangement :

- Une fonctionnalité a son dossier dans `features/` : les écrans à la racine, leurs cartes et dialogues dans `widgets/`.
- Un widget utilisé par plusieurs fonctionnalités va dans `shared/widgets/`.
- Les services et la base de données partagés restent dans `core/`.
- Les montants et les dates s'affichent avec `formatFcfa` et `formatDate` (`core/utils/`), sans copie locale.
- Les tests des fonctionnalités, de `core/` et de `shared/` suivent les mêmes dossiers dans `test/`.

### 8.3 Navigation

GoRouter organise cinq branches principales dans une navigation à onglets :

1. `/home` — Accueil
2. `/activities` — Activités
3. `/statistics` — Statistiques
4. `/savings` — Épargne
5. `/settings` — Paramètres

Le bouton retour d'Android ferme d'abord la page ou la fenêtre ouverte ; depuis un onglet autre qu'Accueil, il ramène à Accueil ; seul Accueil quitte l'application.

Les écrans secondaires (formulaires, détails, portefeuilles, budget mensuel et dettes/prêts) sont accessibles au-dessus de cette navigation. L'état des onglets doit être préservé lors des changements de section.

### 8.4 Sécurité du PIN

Le PIN est composé de quatre chiffres. Le service actuel utilise :

- PBKDF2.
- HMAC-SHA256.
- 600 000 itérations.
- Sel aléatoire de 16 octets.
- Stockage du sel et du hash dans `flutter_secure_storage`.

La sauvegarde automatique d'Android vers le compte Google est désactivée (`allowBackup="false"`) : les données financières ne quittent l'appareil que par un export ou une sauvegarde manuelle.

Le PIN n'est pas enregistré en clair. La politique V1 ne comporte pas de compteur de tentatives incorrectes ni de verrouillage temporaire automatique.

### 8.5 Base de données

- Fichier SQLite : `smart_budget.sqlite`.
- Emplacement : répertoire documents privé de l'application.
- Connexion : Drift `LazyDatabase` et `NativeDatabase.createInBackground`.
- Version de schéma actuelle dans la branche documentée : **7**.
- L'instance `appDatabase` est un singleton partagé.

---

## 9. Modèle de données

Tables présentes dans la base actuelle :

| Table | Rôle |
|---|---|
| `wallets` | Portefeuilles : nom, type, date de création. |
| `transactions` | Revenus, dépenses, soldes initiaux et mouvements financiers. |
| `expense_categories` | Catégories de dépenses réutilisables, y compris les catégories par défaut. |
| `savings_goals` | Objectifs d'épargne, montant cible, échéance et état de clôture. |
| `savings_transactions` | Versements, retraits et mouvements associés aux objectifs d'épargne. |
| `debts_loans` | Dossiers de dettes et de prêts, montants, échéances et clôture/abandon. Le type `debt` signifie que l'utilisateur doit de l'argent ; `loan` signifie qu'une somme lui est due. |
| `debt_loan_repayments` | Historique des remboursements et paiements reçus ; les lignes annulées sont conservées avec leur statut pour garder une trace d'audit. |
| `monthly_budgets` | Budgets mensuels, stockés dans une table créée par SQL. |
| `app_settings` | Réglages liés aux données financières et inclus dans les sauvegardes, comme le renouvellement du budget. |

Les clés étrangères sont activées à chaque ouverture de la base, et les mouvements d'épargne orphelins laissés par d'anciennes suppressions d'objectifs sont alors nettoyés. Les clés étrangères et suppressions en cascade doivent être respectées lors des opérations de maintenance et de restauration. La table `monthly_budgets` est créée par SQL dans la stratégie de migration, même si elle n'est pas déclarée comme une table Drift dans l'annotation `@DriftDatabase`.

---

## 10. Navigation et écrans

| Espace | Écran(s) et rôle |
|---|---|
| Accueil | Vue financière synthétique, raccourcis et transactions récentes. |
| Activités | Historique, filtres, ajout de revenu et ajout de dépense. |
| Statistiques | Résumés, répartition par catégorie et comparaisons temporelles. |
| Épargne | Objectifs, versements, retraits, progression, modification, clôture et suppression. |
| Paramètres | Sécurité, préférences, gestion financière, sauvegarde/restauration, export et informations. |
| Dettes et prêts | Dossiers à rembourser/à recevoir, détail, remboursements et historique. |
| Portefeuilles | Liste, ajout, détail, modification et historique. |
| Budget mensuel | Configuration et suivi du budget du mois. |

---

## 11. Environnement de développement

Environnement utilisé lors des derniers tests du projet :

- macOS 15.4 sur Mac Intel.
- Flutter 3.50.3 stable.
- Dart 3.14.3.
- Android SDK avec compilation Android API 37.
- Appareil physique de test : Samsung Galaxy S23 (SM-S911U1), Android 17 / API 37.
- Le projet est développé en priorité et testé sur Android.

Le support d'autres plateformes Flutter ne signifie pas que toutes les fonctions natives (notifications, stockage sécurisé, biométrie) y ont été validées.

### Installation

Depuis la racine du projet :

```bash
flutter pub get
```

### Génération du code Drift

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Analyse statique

```bash
flutter analyze
```

### Tests

```bash
flutter test
```

### Lancement sur Android

```bash
flutter devices
flutter run -d <device_id>
```

Remplacer `<device_id>` par l'identifiant retourné par `flutter devices`.

### Version de publication

La version de publication est signée avec une clé privée, décrite dans `android/key.properties`. Ce fichier et la clé ne sont jamais ajoutés au dépôt :

```properties
storeFile=/chemin/vers/la-cle.jks
storePassword=...
keyAlias=smart_budget
keyPassword=...
```

```bash
flutter build apk --release --target-platform android-arm64
```

Sans `key.properties`, l'APK de publication n'est pas signé et ne s'installe pas. La clé et son mot de passe doivent être conservés en lieu sûr : une mise à jour doit être signée avec la même clé.

La version de test et la version de publication ont des signatures différentes. Pour passer de l'une à l'autre, il faut enregistrer une sauvegarde manuelle hors de l'application, désinstaller, installer, puis restaurer. Désinstaller efface les données de l'application.

### Compilation de la version Windows

Le dépôt contient un workflow GitHub Actions qui compile automatiquement la version Windows sur un runner Windows distant. Il peut être lancé manuellement depuis l'onglet **Actions** de GitHub ou automatiquement à chaque push sur `fix/initial-pin-and-wallet-sync`.

Le workflow :

1. Génère les fichiers de plateforme Windows Flutter.
2. Installe les dépendances avec `flutter pub get`.
3. Compile l'application en mode Release avec `flutter build windows --release`.
4. Regroupe l'exécutable et ses bibliothèques/fichiers nécessaires dans `SmartBudget-Windows.zip`.
5. Publie cette archive comme artefact GitHub Actions pendant 14 jours.

Pour récupérer l'application : ouvrir l'exécution réussie dans **Actions**, puis télécharger l'artefact **SmartBudget-Windows**. Après extraction, lancer `smart_budget.exe`. Il faut conserver les DLL et le dossier `data` à côté de l'exécutable : le fichier EXE seul ne suffit pas.

La compilation Windows est automatisée, mais les parcours Windows (stockage sécurisé du PIN, base SQLite, notifications, sauvegarde/restauration et export PDF) doivent encore être testés sur Windows avant de déclarer cette plateforme validée.

---

## 12. Tests et validation

Les validations rapportées pendant le développement comprennent :

- Analyse statique Flutter sans problème à plusieurs étapes, dont après les derniers changements du module Épargne.
- Tests PIN réussis.
- Suite `flutter test` validée à 79 tests le 27 décembre 2026.
- Tests automatisés du service dettes/prêts présents dans `test/core/database/debt_loan_service_test.dart`.
- Tests sur appareil Android physique.

Le workflow GitHub Actions `Tests` lance `flutter analyze` et `flutter test` à chaque push, sur toutes les branches. Il relance aussi les tests des graphiques dans le fuseau de Paris, car les erreurs de changement d'heure n'apparaissent pas à Bamako ou Dakar.

Ces résultats sont des validations datées du développement ; il faut relancer `flutter analyze` et `flutter test` après chaque modification significative et avant une livraison.

---

## 13. État du dépôt Git

Dépôt : [xemesis-01/smart_budget](https://github.com/xemesis-01/smart_budget)

Branches observées lors de la documentation :

| Branche | Rôle / état |
|---|---|
| `main` | Branche principale, en retard sur le développement courant. |
| `fix/initial-pin-and-wallet-sync` | Branche de développement active utilisée pour les fonctionnalités documentées. |

Au moment de cette mise à jour, la branche `fix/initial-pin-and-wallet-sync` était en avance de **129 commits** sur `main`. Le README est donc mis à jour sur cette branche pour refléter le code le plus récent, sans déplacer ni fusionner les branches.

Les messages de commits montrent notamment le développement progressif de l'accueil, des activités, des portefeuilles, de l'épargne, des statistiques, du budget mensuel, des catégories et des dettes/prêts.

---

## 14. Règles de contribution au projet

Pour préserver la stabilité de Smart Budget :

1. Lire le code existant et les services concernés avant toute modification.
2. Vérifier la branche active et son dernier commit avant d'intervenir.
3. Ne pas remplacer un fichier complet sans avoir consulté sa version actuelle.
4. Ne pas modifier les écrans ou fonctionnalités déjà validés lorsqu'une correction ciblée suffit.
5. Conserver le design actuel ; toute évolution visuelle doit être explicitement décidée.
6. Respecter la source de vérité financière : les soldes sont calculés à partir des opérations.
7. Préserver l'historique et les relations entre portefeuilles, transactions, épargne et dettes/prêts.
8. Pour chaque étape, effectuer une modification limitée, puis lancer `flutter analyze` et les tests concernés.
9. Tester les parcours sensibles sur Android physique, notamment PIN, mouvements de portefeuille, suppression et restauration.
10. Ne jamais marquer une fonctionnalité comme terminée avant qu'elle ait été testée.

### Priorité de travail immédiate

La restauration est validée sur le Samsung Galaxy S23. La sauvegarde automatique hebdomadaire vient d'être implémentée et doit maintenant être analysée et testée sur l'appareil Android. Les fonctions d'exportation et les autres options Paramètres seront traitées séparément, sans refonte de leur présentation.
