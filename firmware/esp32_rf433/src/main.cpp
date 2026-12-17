#include <Arduino.h>
#include <NimBLEDevice.h>
#include <RCSwitch.h>

// ============================================================================
// Configuração de Hardware (ESP32 WROOM-32)
// ============================================================================
// Ligação do receptor RF 433 MHz:
//   VCC  -> 3V3
//   GND  -> GND
//   DATA -> GPIO 4 (pino D4)
constexpr int kRfReceivePin = 4;

// Botão BOOT nativo da placa ESP32 (GPIO 0, ativo em LOW).
// Permite disparar um evento RF de teste mesmo antes de ligar o receptor 433 MHz.
constexpr int kBootButtonPin = 0;

// ============================================================================
// Identificadores BLE (devem ser idênticos aos usados no app Flutter)
// ============================================================================
constexpr const char* kDeviceName = "ESP32-IoT-RF433";
constexpr const char* kServiceUuid = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
constexpr const char* kRfCharUuid = "beb5483e-36e1-4688-b7f5-ea07361b26a8";

RCSwitch rfSwitch;
NimBLECharacteristic* rfCharacteristic = nullptr;
bool deviceConnected = false;

unsigned long lastBootPressMs = 0;
uint32_t testCounter = 1;

class ServerCallbacks : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer* server, NimBLEConnInfo& connInfo) override {
    deviceConnected = true;
    Serial.printf("[BLE] Cliente conectado: %s\n", connInfo.getAddress().toString().c_str());
  }

  void onDisconnect(NimBLEServer* server, NimBLEConnInfo& connInfo, int reason) override {
    deviceConnected = false;
    Serial.printf("[BLE] Cliente desconectado (reason=%d). Reiniciando advertising...\n", reason);
    NimBLEDevice::startAdvertising();
  }
};

/// Envia o pacote capturado em JSON compacto via BLE Notify e registra no Serial.
void notifyRfEvent(unsigned long code, unsigned int bits, unsigned int protocol, const char* source) {
  char payload[128];
  snprintf(
      payload,
      sizeof(payload),
      "{\"code\":%lu,\"bits\":%u,\"proto\":%u,\"src\":\"%s\"}",
      code,
      bits,
      protocol,
      source);

  Serial.printf("[RF433] %s\n", payload);

  if (rfCharacteristic != nullptr) {
    rfCharacteristic->setValue(reinterpret_cast<const uint8_t*>(payload), strlen(payload));
    if (deviceConnected) {
      rfCharacteristic->notify();
    }
  }
}

void setupBle() {
  NimBLEDevice::init(kDeviceName);

  NimBLEServer* server = NimBLEDevice::createServer();
  server->setCallbacks(new ServerCallbacks());

  NimBLEService* service = server->createService(kServiceUuid);
  // No NimBLE, o descritor CCCD (0x2902) é criado automaticamente para NOTIFY.
  rfCharacteristic = service->createCharacteristic(
      kRfCharUuid,
      NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY);

  rfCharacteristic->setValue("{\"status\":\"ready\"}");
  service->start();

  NimBLEAdvertising* advertising = NimBLEDevice::getAdvertising();
  advertising->setName(kDeviceName);
  advertising->addServiceUUID(kServiceUuid);
  advertising->start();

  Serial.printf("[BLE] Anunciando como '%s'\n", kDeviceName);
}

void setup() {
  Serial.begin(115200);
  delay(300);
  Serial.println("\n=== IoT Signals - ESP32 BLE + RF 433 MHz ===");

  pinMode(kBootButtonPin, INPUT_PULLUP);

  // Habilita leitura do receptor RF 433 MHz via interrupção no GPIO 4.
  rfSwitch.enableReceive(digitalPinToInterrupt(kRfReceivePin));
  Serial.printf("[RF433] Receptor habilitado no GPIO %d\n", kRfReceivePin);

  setupBle();
}

void loop() {
  // 1. Verifica se chegou algum pacote real do receptor RF 433 MHz.
  if (rfSwitch.available()) {
    const unsigned long code = rfSwitch.getReceivedValue();
    const unsigned int bits = rfSwitch.getReceivedBitlength();
    const unsigned int protocol = rfSwitch.getReceivedProtocol();

    if (code != 0) {
      notifyRfEvent(code, bits, protocol, "rf433");
    }
    rfSwitch.resetAvailable();
  }

  // 2. Botão BOOT (GPIO 0) dispara um pacote de teste com debounce de 500 ms.
  if (digitalRead(kBootButtonPin) == LOW) {
    const unsigned long now = millis();
    if (now - lastBootPressMs > 500) {
      lastBootPressMs = now;
      notifyRfEvent(5592320UL + testCounter++, 24, 1, "boot_test");
    }
  }

  delay(20);
}
