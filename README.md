# Chromium stable pour Orange Pi RV2

Projet de construction et de distribution de Chromium stable pour l'Orange Pi RV2 (RISC-V, SpacemiT X60) sous Armbian Ubuntu 24.04 Noble.

## Objectifs

- cible `riscv64`, optimisation `spacemit-x60` ;
- sandbox Chromium conservée ;
- codecs propriétaires et interface Widevine, avec validation de lecture obligatoire sur le matériel ;
- synchronisation Google via des identifiants OAuth personnels fournis à l'exécution, jamais publiés dans ce dépôt ;
- trousseau de secrets de l'environnement de bureau ;
- paquet Debian `riscv64` reproductible et dépôt APT signé.

## État

La première construction stable `158.0.8127.107` est en cours sur la VM de compilation hébergée par Yogurt. Le paquet ne doit être déployé qu'après compilation réussie, prétests et validation sur le RV2.

## Organisation

- `patches/` : correctifs RISC-V et SpacemiT X60 ;
- `packaging/` : arguments GN et recettes de paquet ;
- `scripts/` : compilation, validation et publication ;
- `apt/` : publication du dépôt APT signé, sans clé privée ;
- `docs/` : installation, validation et exploitation.

## Secrets

Ne jamais committer `GOOGLE_API_KEY`, `GOOGLE_DEFAULT_CLIENT_SECRET`, une clé privée GPG, un jeton GitHub ou un mot de passe. Les identifiants Google sont injectés localement dans l'environnement utilisateur du RV2.
