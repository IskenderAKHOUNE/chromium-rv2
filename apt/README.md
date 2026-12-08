# Dépôt APT

La publication utilisera une arborescence Debian standard : `dists/stable/main/binary-riscv64/`, `pool/main/` et les index `Packages`, `Release`, `InRelease` et `Release.gpg`.

- Suite : `stable`
- Composant : `main`
- Architecture : `riscv64`
- Signature : clé GPG dédiée au projet, privée conservée uniquement sur Yogurt
- Hébergement public : branche de publication servie par GitHub Pages

Le `.deb` seul ne constitue pas un dépôt APT. Chaque publication devra régénérer les index, signer les métadonnées et être testée avec `apt update`, téléchargement du paquet et vérification de sa signature avant annonce.

Les clés privées, identifiants OAuth et jetons GitHub sont exclus de cette arborescence.
