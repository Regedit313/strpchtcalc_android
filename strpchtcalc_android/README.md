# strpchtcalc_android

Calculateur de tokens et de cotisations URSSAF pour Termux. Installer avec zip2app. Le dossier de données et le JSON sont créés automatiquement au lancement si le stockage est accessible. Lancer le setup (9) si le stockage ou jq ne sont pas disponibles. Le raccourci est géré par zip2app.

- Calcul simple : tokens, dollars, euros bruts, URSSAF et net.
- Calcul de session : différence entre deux soldes et total final. Un solde initial nul est accepté ; un solde final inférieur est refusé.
- Calcul URSSAF : montant reçu en euros, cotisations et net.
- Paramètres : taux URSSAF (27,8 % initialement) et conversion USD/EUR (0,91 initialement). Ces valeurs sont modifiables et ne sont pas actualisées automatiquement.

Un token vaut 0,05 USD. Le brut en euros est tronqué au centime, puis le net est tronqué au centime ; les cotisations sont la différence (arrondi supérieur). Les calculs utilisent des entiers, sans approximation flottante. Les montants reçus acceptent deux décimales, les paramètres jusqu'à six. Virgule ou point acceptés. Les paramètres sont limités à 100 (conversion strictement positive). Les tokens acceptent jusqu'à neuf chiffres.

Les paramètres sont conservés dans `strpchtcalc_data/strpchtcalc.json`, hors du dossier d'installation. Le lancement et le setup ne remplacent pas un JSON existant. Un JSON invalide est signalé sans être écrasé. Aucun historique, aucune connexion requise après installation de jq.

Les indications de retour sont affichées séparément des champs de saisie. Entrée annule une saisie ; 0 annule également lorsque le champ l’indique. Un taux URSSAF nul et un solde initial nul restent acceptés.
