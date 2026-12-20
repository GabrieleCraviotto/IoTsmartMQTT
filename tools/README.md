# Nota:

Bisogna convertire tutti gli script in python multipiattaforma!

Bisogna anche creare il `requirements.txt` per `Dependabot`!

Alcuni esempi preliminari di comandi:

## Help
python arduino.py help

## Tenta di aggiungere arduino-cli al PATH
python arduino.py fix-path

## Installa/aggiorna gli indici
python arduino.py setup

## Compila in build/
python arduino.py compile

## Carica il firmware già compilato
python arduino.py --port COM3 upload

## Compila e carica
python arduino.py --port COM3 compile-upload

## Pulisce build/
python arduino.py clean