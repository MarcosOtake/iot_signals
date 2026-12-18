# IoT Signals

[![CI](https://github.com/MarcosOtake/iot_signals/actions/workflows/ci.yml/badge.svg)](https://github.com/MarcosOtake/iot_signals/actions/workflows/ci.yml)

Aplicativo **Flutter + Kotlin (Android) + ESP32 (C++)** para diagnóstico em tempo real de sinais **Wi-Fi**, **Bluetooth Low Energy (BLE)** e pacotes **RF 433 MHz**, com geração de **laudo técnico em PDF** e **modo simulação** para execução em emulador.

---

## Demonstração (15s)

> _Espaço reservado para o vídeo/GIF de 15s gravado no Android 13 + ESP32 WROOM-32 (arraste o MP4/GIF para o editor do GitHub ou salve em `docs/demo.gif`)._

---

## Funcionalidades

- **Monitor Wi-Fi nativo via `EventChannel` (Android 13 / API 33):**
  - Leitura contínua usando `ConnectivityManager` + `NetworkCallback` (`FLAG_INCLUDE_LOCATION_INFO`), substituindo a API depreciada `WifiManager.connectionInfo`.
  - Métricas em tempo real: **RSSI (dBm)**, banda (`2.4 GHz` / `5 GHz`), frequência, canal calculado, padrão (`Wi-Fi 4/5/6/7`), velocidade do link (`Mbps`), segurança (`WPA2`/`WPA3`), IP local IPv4 e validação de acesso à internet.
  - Detecção de desconexão Wi-Fi com **reconexão automática** sem travar em loading.
- **Gráfico de RSSI em tempo real (`fl_chart`):**
  - Janela deslizante imutável de 30 segundos, eixo Y fixo (`-100` a `-30 dBm`) e cor dinâmica por qualidade do sinal.
- **Scanner BLE + Ponte ESP32 RF 433 MHz (`flutter_blue_plus` + `NimBLE-Arduino`):**
  - Descoberta de dispositivos BLE próximos ordenados por RSSI.
  - Conexão GATT com o firmware `firmware/esp32_rf433/` recebendo pacotes RF 433 MHz via `Notify` em tempo real, com detecção de queda de energia do ESP32 preservando o histórico capturado.
- **Laudo Técnico em PDF (`pdf` + `printing`):**
  - Exporta relatório A4 com parecer automático, estatísticas de RSSI (mín/média/máx), histórico recente, lista BLE e pacotes RF 433 MHz capturados.
- **Modo Simulação (`--dart-define=SIMULATION=true`):**
  - Troca apenas os datasources no `get_it` para rodar e testar todas as telas (Wi-Fi, BLE e RF 433 MHz) em emulador sem hardware físico.

---

## Arquitetura e Fluxo de Dados

Organização **feature-first** com Clean Architecture (`domain` → `data` → `presentation`) e injeção de dependência centralizada em `lib/core/di/injection.dart` (`get_it`):

```mermaid
flowchart LR
    subgraph Hardware / Nativo
        K["Android Kotlin<br/>ConnectivityManager + EventChannel"]
        E["ESP32 WROOM-32<br/>NimBLE + RF 433 MHz (rc-switch)"]
    end

    subgraph Data
        WD["WifiSignalDatasource<br/>(Native / Simulated)"]
        BD["BleDatasource<br/>(Native / Simulated)"]
        WR["WifiRepositoryImpl"]
        BR["BleRepositoryImpl"]
    end

    subgraph Presentation
        WC["WifiEventCubit"]
        BC["BleCubit"]
        UI["HomePage<br/>WifiPage + RssiChart | BlePage"]
    end

    subgraph Report
        PDF["PdfReportGenerator<br/>(Laudo A4 + Share)"]
    end

    K --> WD --> WR --> WC --> UI
    E -->|BLE GATT Notify| BD --> BR --> BC --> UI
    WC --> PDF
    BC --> PDF
```

---

## Como executar

### 1. Modo real (Android físico)
```bash
flutter pub get
flutter run
```

### 2. Modo simulação (Emulador — sem hardware físico)
```bash
flutter run --dart-define=SIMULATION=true
```

### 3. Testes unitários e análise estática
```bash
flutter analyze
flutter test
```

### 4. Firmware ESP32 WROOM-32 (opcional, via PlatformIO CLI)
Ligação do receptor RF 433 MHz: `VCC → 3V3`, `GND → GND`, `DATA → GPIO 4 (D4)`.
*(O botão `BOOT` na placa também envia pacotes de teste sem precisar do receptor ligado.)*

```bash
pio run -d firmware/esp32_rf433 -t upload
pio device monitor -d firmware/esp32_rf433
```

---

## Pipeline CI/CD

O workflow em [.github/workflows/ci.yml](.github/workflows/ci.yml) executa em todo push e pull request:
1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. `flutter build apk --release` (anexando o APK como artefato)
5. Distribuição automática no **Firebase App Distribution** em pushes na `main` (quando `FIREBASE_APP_ID` e `FIREBASE_CREDENTIALS` estiverem configurados nos Secrets do GitHub).
