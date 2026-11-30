#include <WiFi.h>
#include <WebServer.h>
#include <Preferences.h>
#include "index_html.h"

// DE10-Lite <-> ESP32-WROOM-32: GPIO17 TX2 -> Arduino D0 (AB5),
// Arduino D1 (AB6) -> GPIO16 RX2. GND comum. 3,3 V. UART 115200 8N1.
// Alterar a senha do AP para demonstracoes em locais publicos.
// IRQ opcional FPGA D4 (AB9) -> ESP32 GPIO21. Sem o fio, deixe zero.
#define ENABLE_FPGA_IRQ 0
#define FPGA_IRQ_GPIO 21
static const char* AP_SSID="DE10-V5";
static const char* AP_PASS="FPGA2026!";
// Controle de acesso OPCIONAL para escrita HTTP. Habilite e troque a senha.
// HTTP nao e criptografado; utilize apenas na rede Wi-Fi de laboratorio.
#define ENABLE_HTTP_AUTH 0
static const char* AUTH_USER="operador";
static const char* AUTH_PASS="TROCAR_SENHA_ANTES_DE_HABILITAR";

WebServer servidor(80);
HardwareSerial fpga(2);
Preferences prefs;

struct StatusFPGA {
  bool valid=false;
  uint8_t mode=0,flags=0,meta=0,ackSeq=0,ackResult=0;
  uint8_t displaySource=0,autoMode=1,alarmCode=0,alarmAck=0,submode=0;
  uint8_t alarmEvents=0;
  uint16_t value=0,switches=0,key0Events=0,key1Events=0;
  uint16_t sevenseg=0,leds=0,goodPackets=0,badPackets=0,uptime=0;
  uint32_t last=0;
} statusFPGA;

struct EventEntry { uint32_t ms; String text; };
static const uint8_t EVENT_MAX=48;
EventEntry events[EVENT_MAX];
uint8_t eventHead=0,eventLen=0;
uint32_t txCount=0,ackCount=0,crcFaults=0,statusCount=0,timeOuts=0;
uint32_t lastLatency=0,avgLatency=0;
uint32_t lastPoll=0,lastTx=0;
uint8_t nextSeq=1;
uint8_t frame[28]={0};
uint8_t phase=0;  // 0 aguarda 5B, 1..28 dados, 29 CRC
uint8_t parseCRC=0;
uint8_t savedMode=0,savedDisplay=0,savedAuto=1,savedEnabled=1;
uint8_t rememberedA[12]={0},rememberedB[12]={0};
uint8_t observedMode=255,observedAlarm=255;
uint16_t observedSW=0xFFFF,observedLEDR=0xFFFF;
uint16_t observedKEY0=0xFFFF;
struct TrendSample { uint32_t ms; uint8_t mode; uint16_t value; uint16_t switches; uint16_t leds; };
static const uint8_t TREND_CAP=96;
TrendSample trendBuffer[TREND_CAP];
uint8_t trendHead=0,trendLen=0;

// MODBUS RTU opcional (UART1). Hardware obrigatorio: transceptor RS-485 3,3 V.
// GPIO25 RX, GPIO26 TX, GPIO27 DE/RE. Nunca conectar RS-485 a GPIO diretamente.
#define ENABLE_RS485_MODBUS 0
#if ENABLE_RS485_MODBUS
HardwareSerial rs485(1);
static const uint8_t RS485_RX=25,RS485_TX=26,RS485_EN=27,RS485_ADDR=1;
uint8_t mbBuf[16]; uint8_t mbCount=0; uint32_t mbLastByte=0;
uint16_t crcModbus(const uint8_t* p, uint8_t n) {
  uint16_t crc=0xFFFF;
  for(uint8_t i=0;i<n;i++) {crc^=p[i];for(uint8_t k=0;k<8;k++) crc=(crc&1)?uint16_t((crc>>1)^0xA001):uint16_t(crc>>1);}
  return crc;
}
uint16_t registerModbus(uint16_t address) {
  switch(address) {
    case 0:return statusFPGA.mode;
    case 1:return statusFPGA.value;
    case 2:return statusFPGA.leds;
    case 3:return statusFPGA.switches;
    case 4:return statusFPGA.flags;
    case 5:return statusFPGA.goodPackets;
    case 6:return statusFPGA.badPackets;
    case 7:return statusFPGA.key0Events;
    case 8:return statusFPGA.key1Events;
    case 9:return statusFPGA.uptime;
    default:return 0;
  }
}
void serviceModbus() {
  while(rs485.available()) {
    uint8_t b=uint8_t(rs485.read());
    if(mbCount<sizeof(mbBuf)) mbBuf[mbCount++]=b;
    else mbCount=0;
    mbLastByte=millis();
  }
  if(mbCount && millis()-mbLastByte>5) { // RTU silencioso: >3,5 caracteres em 9600 baud (~4ms)
    if(mbCount==8 && mbBuf[0]==RS485_ADDR && mbBuf[1]==3) {
      uint16_t crc=crcModbus(mbBuf,6);
      if(mbBuf[6]==(crc&255) && mbBuf[7]==(crc>>8)) {
        uint16_t first=(uint16_t(mbBuf[2])<<8)|mbBuf[3];
        uint16_t quantity=(uint16_t(mbBuf[4])<<8)|mbBuf[5];
        if(quantity>=1 && quantity<=10 && first+quantity<=10) {
          uint8_t resp[25];resp[0]=RS485_ADDR;resp[1]=3;resp[2]=uint8_t(quantity*2);
          for(uint16_t i=0;i<quantity;i++){
            uint16_t x=registerModbus(first+i);resp[3+i*2]=uint8_t(x>>8);resp[4+i*2]=uint8_t(x);
          }
          uint8_t n=uint8_t(3+quantity*2);uint16_t c=crcModbus(resp,n);
          resp[n++]=uint8_t(c);resp[n++]=uint8_t(c>>8);
          digitalWrite(RS485_EN,HIGH);delayMicroseconds(100);rs485.write(resp,n);rs485.flush();
          delayMicroseconds(120);digitalWrite(RS485_EN,LOW);
        }
      }
    }
    mbCount=0;
  }
}
#endif


uint8_t crc8_step(uint8_t crc,uint8_t data) {
  crc^=data;
  for(uint8_t k=0;k<8;k++) crc=(crc&0x80)?uint8_t((crc<<1)^0x07):uint8_t(crc<<1);
  return crc;
}

void recordEvent(const String &s) {
  events[eventHead]={millis(),s};
  eventHead=(eventHead+1)%EVENT_MAX;
  if(eventLen<EVENT_MAX) eventLen++;
  Serial.println(String("EVENTO: ")+s);
}
String escapeJson(const String &s) {
  String result="\"";
  for(size_t i=0;i<s.length();i++) {
    char c=s[i];
    if(c=='"'||c=='\\') {result+='\\';result+=c;}
    else if(c=='\n') result+="\\n";
    else if(static_cast<uint8_t>(c)>=32) result+=c;
  }
  return result+'"';
}

bool allowed() {
#if ENABLE_HTTP_AUTH
  if(!servidor.authenticate(AUTH_USER,AUTH_PASS)) {
    servidor.requestAuthentication(BASIC_AUTH,"DE10 Control");
    return false;
  }
#endif
  return true;
}

uint8_t sendCommand(uint8_t cmd,uint8_t val) {
  const uint8_t seq=nextSeq++;
  uint8_t p[5]={0xA6,cmd,val,seq,0};
  uint8_t crc=0;
  for(uint8_t i=0;i<4;i++) crc=crc8_step(crc,p[i]);
  p[4]=crc;
  fpga.write(p,sizeof(p));
  txCount++;lastTx=millis();
  return seq;
}
void requestStatus() {
  const uint8_t p[]={0xA5,0xF0,0x00,0xAA}; // XOR antigo: F0 ^ 00 ^ 5A = AA
  fpga.write(p,sizeof(p));
}

void onFrame() {
  if(frame[0]>11) return;
  const uint8_t lastSeq=statusFPGA.ackSeq;
  statusFPGA.mode=frame[0];statusFPGA.flags=frame[1];
  statusFPGA.value=(uint16_t(frame[3])<<8)|frame[2];
  statusFPGA.switches=(uint16_t(frame[5]&3)<<8)|frame[4];
  statusFPGA.meta=frame[6];statusFPGA.submode=(frame[6]>>5)&3;
  statusFPGA.key0Events=(uint16_t(frame[8])<<8)|frame[7];
  statusFPGA.sevenseg=(uint16_t(frame[10])<<8)|frame[9];
  statusFPGA.leds=(uint16_t(frame[12]&3)<<8)|frame[11];
  statusFPGA.ackSeq=frame[13];statusFPGA.ackResult=frame[14];
  statusFPGA.goodPackets=(uint16_t(frame[16])<<8)|frame[15];
  statusFPGA.badPackets=(uint16_t(frame[18])<<8)|frame[17];
  statusFPGA.uptime=(uint16_t(frame[20])<<8)|frame[19];
  statusFPGA.displaySource=frame[21];statusFPGA.autoMode=frame[22];
  statusFPGA.alarmCode=frame[23];statusFPGA.alarmAck=frame[24];
  statusFPGA.key1Events=(uint16_t(frame[26])<<8)|frame[25];
  statusFPGA.alarmEvents=frame[27];
  statusFPGA.last=millis();statusFPGA.valid=true;statusCount++;
  trendBuffer[trendHead]={millis(),statusFPGA.mode,statusFPGA.value,statusFPGA.switches,statusFPGA.leds};
  trendHead=(trendHead+1)%TREND_CAP;
  if(trendLen<TREND_CAP) trendLen++;
  if(statusFPGA.ackSeq!=lastSeq) {
    ackCount++;
    lastLatency=millis()-lastTx;
    avgLatency=avgLatency==0?lastLatency:(avgLatency*7+lastLatency)/8;
  }
  if(observedMode!=statusFPGA.mode) {
    recordEvent("FPGA: modo "+String(statusFPGA.mode+1));
    observedMode=statusFPGA.mode;
  }
  if(observedAlarm!=statusFPGA.alarmCode) {
    recordEvent(statusFPGA.alarmCode ? "ALARME simulado: codigo "+String(statusFPGA.alarmCode) : "Alarme normalizado");
    observedAlarm=statusFPGA.alarmCode;
  }
  if(observedSW!=statusFPGA.switches) {
    if(observedSW!=0xFFFF) recordEvent("Chaves alteradas: 0x"+String(statusFPGA.switches,HEX));
    observedSW=statusFPGA.switches;
  }
  if(observedKEY0!=statusFPGA.key0Events) {
    if(observedKEY0!=0xFFFF) recordEvent("KEY0 pressionado");
    observedKEY0=statusFPGA.key0Events;
  }
  observedLEDR=statusFPGA.leds;
}
void readFPGA() {
  while(fpga.available()) {
    uint8_t b=uint8_t(fpga.read());
    if(phase==0) {
      if(b==0x5B) {phase=1;parseCRC=crc8_step(0,b);}
    } else if(phase<=28) {
      frame[phase-1]=b;
      parseCRC=crc8_step(parseCRC,b);
      phase++;
    } else {
      if(parseCRC==b) onFrame();
      else crcFaults++;
      phase=0;
    }
  }
}

// Retorna true apenas depois de observar ACK da sequencia enviada.
bool waitAck(uint8_t seq,uint16_t timeoutMs=180) {
  const uint32_t start=millis();
  while(millis()-start<timeoutMs) {
    readFPGA();
    if(statusFPGA.valid && statusFPGA.ackSeq==seq && statusFPGA.last>=start) return true;
    delay(1);
  }
  timeOuts++;
  return false;
}

bool execute(uint8_t c,uint8_t v,const String& label) {
  const uint8_t s=sendCommand(c,v);
  bool done=waitAck(s);
  if(done) recordEvent(label+" (ACK "+String(statusFPGA.ackResult)+")");
  else recordEvent(label+" (sem ACK)");
  return done && statusFPGA.ackResult==0;
}

bool validCommand(int c,int v) {
  if(v<0||v>255) return false;
  bool known=(c==1||c==3||(c>=16&&c<=20)||(c>=33&&c<=37)||c==48||c==49);
  if(!known||(c==19&&v>2)||(c==1&&v>11)||(c==3&&v>1)||(c==37&&v>5)||
     (c==48&&v>1)||(c==49&&v>1)) return false;
  return true;
}

void routeCmd() {
  if(!allowed())return;
  if(!servidor.hasArg("c")||!servidor.hasArg("v")) {
    servidor.send(400,"application/json","{\"error\":\"missing parameters\"}");return;
  }
  const int c=servidor.arg("c").toInt(),v=servidor.arg("v").toInt();
  if(!validCommand(c,v)) {servidor.send(400,"application/json","{\"error\":\"invalid command\"}");return;}
  const bool ack=execute(uint8_t(c),uint8_t(v),"Comando "+String(c)+"="+String(v));
  if(ack) { // não salvar comandos que a FPGA rejeitou
    if(c==1) savedMode=v;
    if(c==37) savedDisplay=v;
    if(c==48) savedAuto=v;
    if(c==3) savedEnabled=v;
    if(statusFPGA.mode<12) {
      if(c==16) rememberedA[statusFPGA.mode]=v;
      if(c==17) rememberedB[statusFPGA.mode]=v;
    }
  }
  String json="{\"ok\":"+String(ack?"true":"false")+
     ",\"accepted\":"+String(ack?"true":"false")+
     ",\"applied\":null"+
     ",\"seq\":"+String(statusFPGA.ackSeq)+
     ",\"result\":"+String(statusFPGA.ackResult)+"}";
  servidor.sendHeader("Cache-Control","no-store");
  servidor.send(ack?200:504,"application/json",json);
}

void routeStatus() {
  readFPGA();
  const uint32_t age=millis()-statusFPGA.last;
  const bool valid=statusFPGA.valid&&age<3000;
  String j="{\"valid\":"+String(valid?"true":"false")+
     ",\"firmware_esp\":\"5.0.0\",\"fpga_protocol\":"+String(valid?3:0)+
     ",\"mode\":"+String(statusFPGA.mode)+
     ",\"submode\":"+String(statusFPGA.submode)+
     ",\"flags\":"+String(statusFPGA.flags)+
     ",\"value\":"+String(statusFPGA.value)+
     ",\"switches\":"+String(statusFPGA.switches)+
     ",\"local_parameter\":"+String(statusFPGA.switches&15)+
     ",\"uart_heartbeat\":"+String((statusFPGA.meta&8)?"true":"false")+
     ",\"switch_event_parity\":"+String((statusFPGA.meta&16)?"true":"false")+
     ",\"control_source\":\""+String((statusFPGA.meta&1)?"celular":"chaves/botoes")+"\""+
     ",\"display_independente\":"+String((statusFPGA.meta&2)?"true":"false")+
     ",\"function_enabled\":"+String((statusFPGA.meta&4)?"true":"false")+
     ",\"key0_count\":"+String(statusFPGA.key0Events)+
     ",\"key1_count\":"+String(statusFPGA.key1Events)+
     ",\"sevenseg_value\":"+String(statusFPGA.sevenseg)+
     ",\"leds\":"+String(statusFPGA.leds)+
     ",\"auto_mode\":"+String(statusFPGA.autoMode?"true":"false")+
     ",\"display_source\":"+String(statusFPGA.displaySource)+
     ",\"alarm_code\":"+String(statusFPGA.alarmCode)+
     ",\"alarm_ack\":"+String(statusFPGA.alarmAck?"true":"false")+
     ",\"alarm_events\":"+String(statusFPGA.alarmEvents)+
     ",\"ack_seq\":"+String(statusFPGA.ackSeq)+
     ",\"ack_result\":"+String(statusFPGA.ackResult)+
     ",\"rx_good\":"+String(statusFPGA.goodPackets)+
     ",\"rx_bad\":"+String(statusFPGA.badPackets)+
     ",\"rx_frames\":"+String(statusCount)+
     ",\"crc_errors\":"+String(crcFaults)+
     ",\"tx_commands\":"+String(txCount)+
     ",\"acked_commands\":"+String(ackCount)+
     ",\"timeouts\":"+String(timeOuts)+
     ",\"latency_ms\":"+String(lastLatency)+
     ",\"avg_latency_ms\":"+String(avgLatency)+
     ",\"fpga_uptime_s\":"+String(statusFPGA.uptime)+
     ",\"esp_uptime_s\":"+String(millis()/1000)+
     ",\"wifi_rssi\":null"+  // SoftAP nao tem RSSI de cliente confiavel via esta API.
     String(",\"age_ms\":")+String(age)+
     ",\"clients\":"+String(WiFi.softAPgetStationNum())+"}";
  servidor.sendHeader("Cache-Control","no-store");
  servidor.send(200,"application/json",j);
}

void routeEvents() {
  if(!allowed())return;
  String j="[";
  for(uint8_t i=0;i<eventLen;i++) {
    uint8_t idx=(eventHead+EVENT_MAX-eventLen+i)%EVENT_MAX;
    if(i)j+=",";
    j+="{\"ms\":"+String(events[idx].ms)+",\"event\":"+escapeJson(events[idx].text)+"}";
  }
  j+="]";
  servidor.send(200,"application/json; charset=utf-8",j);
}
void routeCsv() {
  if(!allowed())return;
  String csv="ms;evento\n";
  for(uint8_t i=0;i<eventLen;i++) {
    uint8_t idx=(eventHead+EVENT_MAX-eventLen+i)%EVENT_MAX;
    String value=events[idx].text;value.replace("\"","\"\"");
    csv+=String(events[idx].ms)+";\""+value+"\"\n";
  }
  servidor.sendHeader("Content-Disposition","attachment; filename=de10_eventos.csv");
  servidor.send(200,"text/csv; charset=utf-8",csv);
}
void routeSettings() {
  if(!allowed())return;
  if(servidor.hasArg("save")) {
    prefs.begin("de10ctrlv5",false);
    prefs.putUChar("mode",statusFPGA.mode);
    prefs.putUChar("disp",statusFPGA.displaySource);
    prefs.putBool("auto",statusFPGA.autoMode!=0);
    prefs.putBool("enabled",(statusFPGA.meta&4)!=0);
    prefs.putBytes("spA",rememberedA,sizeof(rememberedA));
    prefs.putBytes("spB",rememberedB,sizeof(rememberedB));
    prefs.end();
    recordEvent("Configuracao salva na flash do ESP32");
  }
  if(servidor.hasArg("restore")) {
    prefs.begin("de10ctrlv5",true);
    bool available=prefs.isKey("mode");
    savedMode=prefs.getUChar("mode",0);savedDisplay=prefs.getUChar("disp",0);
    savedAuto=prefs.getBool("auto",true);savedEnabled=prefs.getBool("enabled",true);
    prefs.getBytes("spA",rememberedA,sizeof(rememberedA));
    prefs.getBytes("spB",rememberedB,sizeof(rememberedB));
    prefs.end();
    if(available && savedMode<12) {
      // Restauracao opt-in, aplicando apenas parametros do modo selecionado.
      execute(1,savedMode,"Restaurar modo");
      execute(3,savedEnabled,"Restaurar funcao");
      execute(48,savedAuto,"Restaurar temporizacao");
      execute(37,savedDisplay,"Restaurar visor");
      execute(16,rememberedA[savedMode],"Restaurar parametro A");
      execute(17,rememberedB[savedMode],"Restaurar parametro B");
    }
  }
  servidor.send(200,"application/json","{\"ok\":true,\"mode\":"+String(savedMode)+"}");
}

void routeHealth() {
  readFPGA();
  uint32_t age=millis()-statusFPGA.last;
  bool on=statusFPGA.valid&&age<1500;
  String j="{\"esp_wifi\":true,\"fpga_online\":"+String(on?"true":"false")+
    ",\"fpga_heartbeat\":"+String((statusFPGA.meta&8)?"true":"false")+
    ",\"uart_crc_errors\":"+String(crcFaults)+
    ",\"fpga_rx_errors\":"+String(statusFPGA.badPackets)+
    ",\"timeouts\":"+String(timeOuts)+
    ",\"last_status_ms\":"+String(age)+
    ",\"modbus_rs485_enabled\":"+String(ENABLE_RS485_MODBUS?"true":"false")+"}";
  servidor.send(200,"application/json",j);
}
void routeIO() {
  readFPGA();
  String j="{\"switches\":"+String(statusFPGA.switches)+
    ",\"leds\":"+String(statusFPGA.leds)+
    ",\"key0\":"+String(statusFPGA.key0Events)+
    ",\"key1\":"+String(statusFPGA.key1Events)+
    ",\"mode\":"+String(statusFPGA.mode)+
     ",\"submode\":"+String(statusFPGA.submode)+
    ",\"control_origin\":\""+String((statusFPGA.meta&1)?"remoto":"local")+"\"}";
  servidor.send(200,"application/json",j);
}
void routeTrend() {
  String j="[";
  for(uint8_t i=0;i<trendLen;i++) {
    uint8_t idx=(trendHead+TREND_CAP-trendLen+i)%TREND_CAP;
    const TrendSample &e=trendBuffer[idx];
    if(i)j+=",";
    j+="{\"ms\":"+String(e.ms)+",\"mode\":"+String(e.mode)+
       ",\"value\":"+String(e.value)+",\"switches\":"+String(e.switches)+
       ",\"leds\":"+String(e.leds)+"}";
  }
  j+="]";
  servidor.send(200,"application/json",j);
}
void routeTrendCsv() {
  servidor.setContentLength(CONTENT_LENGTH_UNKNOWN);
  servidor.sendHeader("Content-Disposition","attachment; filename=de10_trend.csv");
  servidor.send(200,"text/csv; charset=utf-8","");
  servidor.sendContent("ms;modo;valor;chaves;leds\n");
  for(uint8_t i=0;i<trendLen;i++) {
    const TrendSample &e=trendBuffer[(trendHead+TREND_CAP-trendLen+i)%TREND_CAP];
    servidor.sendContent(String(e.ms)+";"+String(e.mode+1)+";"+String(e.value)+";"+
                        String(e.switches)+";"+String(e.leds)+"\n");
  }
  servidor.sendContent("");
}
// Quatro receitas independentes na NVS, sempre gravadas explicitamente.
// Cada receita guarda modo, parâmetro A/B, AUTO e estado ligado.
void routeRecipe() {
  if(!allowed())return;
  if(!servidor.hasArg("id")){servidor.send(400,"application/json","{\"error\":\"id ausente\"}");return;}
  int id=servidor.arg("id").toInt();
  if(id<0||id>3){servidor.send(400,"application/json","{\"error\":\"id 0..3\"}");return;}
  String prefix="r"+String(id);
  if(servidor.hasArg("save")) {
    if(!statusFPGA.valid){servidor.send(503,"application/json","{\"error\":\"fpga offline\"}");return;}
    prefs.begin("de10recipev5",false);
    prefs.putUChar((prefix+"m").c_str(),statusFPGA.mode);
    prefs.putUChar((prefix+"a").c_str(),rememberedA[statusFPGA.mode]);
    prefs.putUChar((prefix+"b").c_str(),rememberedB[statusFPGA.mode]);
    prefs.putUChar((prefix+"e").c_str(),((statusFPGA.meta&4)!=0));
    prefs.putUChar((prefix+"t").c_str(),statusFPGA.autoMode);
    prefs.putBool((prefix+"ok").c_str(),true);
    prefs.end();
    recordEvent("Receita "+String(id)+" salva");
  }
  prefs.begin("de10recipev5",true);
  bool available=prefs.getBool((prefix+"ok").c_str(),false);
  uint8_t m=prefs.getUChar((prefix+"m").c_str(),0);
  uint8_t a=prefs.getUChar((prefix+"a").c_str(),0);
  uint8_t b=prefs.getUChar((prefix+"b").c_str(),0);
  uint8_t en=prefs.getUChar((prefix+"e").c_str(),1);
  uint8_t tim=prefs.getUChar((prefix+"t").c_str(),1);
  prefs.end();
  if(servidor.hasArg("apply")) {
    if(!available||m>=12){servidor.send(404,"application/json","{\"error\":\"receita inexistente\"}");return;}
    bool ok=execute(1,m,"Receita: modo") && execute(3,en,"Receita: ligado") &&
      execute(48,tim,"Receita: AUTO");
    if(en) ok=ok && execute(16,a,"Receita: A") && execute(17,b,"Receita: B");
    if(!ok){servidor.send(504,"application/json","{\"ok\":false,\"error\":\"FPGA nao confirmou\"}");return;}
    recordEvent("Receita "+String(id)+" aplicada");
  }
  String j="{\"ok\":true,\"available\":"+String(available?"true":"false")+
      ",\"id\":"+String(id)+",\"mode\":"+String(m)+",\"a\":"+
      String(a)+",\"b\":"+String(b)+",\"enabled\":"+String(en)+
      ",\"auto\":"+String(tim)+"}";
  servidor.send(200,"application/json",j);
}

void setup() {
  Serial.begin(115200);
#if ENABLE_RS485_MODBUS
  pinMode(RS485_EN,OUTPUT);digitalWrite(RS485_EN,LOW);
  rs485.begin(9600,SERIAL_8N1,RS485_RX,RS485_TX);
#endif
#if ENABLE_FPGA_IRQ
  pinMode(FPGA_IRQ_GPIO,INPUT);
#endif
  fpga.begin(115200,SERIAL_8N1,16,17);
  WiFi.mode(WIFI_AP);
  bool started=WiFi.softAP(AP_SSID,AP_PASS);
  if(!started) Serial.println("ERRO ao criar rede Wi-Fi");
  Serial.print("IP: ");Serial.println(WiFi.softAPIP().toString());
  servidor.on("/",HTTP_GET,[](){servidor.send_P(200,"text/html; charset=utf-8",PAGE_HTML);});
  servidor.on("/api/cmd",HTTP_GET,routeCmd);
  servidor.on("/api/status",HTTP_GET,routeStatus);
  servidor.on("/api/events",HTTP_GET,routeEvents);
  servidor.on("/api/events.csv",HTTP_GET,routeCsv);
  servidor.on("/api/settings",HTTP_GET,routeSettings);
  servidor.on("/api/health",HTTP_GET,routeHealth);
  servidor.on("/api/io",HTTP_GET,routeIO);
  servidor.on("/api/trend",HTTP_GET,routeTrend);
  servidor.on("/api/trend.csv",HTTP_GET,routeTrendCsv);
  servidor.on("/api/recipe",HTTP_GET,routeRecipe);
  servidor.on("/manifest.webmanifest",HTTP_GET,[](){
    servidor.send(200,"application/manifest+json","{\"name\":\"DE10 Control\",\"short_name\":\"DE10\",\"start_url\":\"/\",\"display\":\"standalone\",\"background_color\":\"#0b121c\",\"theme_color\":\"#0b121c\"}");
  });
  // Suporte futuro a PWA quando servida por HTTPS. Em http://192.168.4.1,
  // Service Worker nao e disponibilizado pelo navegador (origem nao segura).
  servidor.on("/service-worker.js",HTTP_GET,[](){
    servidor.send(200,"application/javascript",R"SW(
const CACHE='de10-control-v4';
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>c.add('/'))));
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',e=>{
  const u=new URL(e.request.url);
  if(u.pathname.startsWith('/api/'))return;
  e.respondWith(fetch(e.request).catch(()=>caches.match(e.request)));
});
)SW");
  });
  servidor.onNotFound([](){servidor.send(404,"text/plain","404");});
  servidor.begin();
  recordEvent("Servidor Wi-Fi iniciado; aguardando FPGA V4");
}
void loop() {
#if ENABLE_RS485_MODBUS
  serviceModbus();
#endif
  servidor.handleClient();
  readFPGA();
  // Em modo IRQ, acorda a consulta ao notar um evento local;
  // mantém polling a cada 400 ms para resiliência.
#if ENABLE_FPGA_IRQ
  if(digitalRead(FPGA_IRQ_GPIO)==HIGH && millis()-lastPoll>=40) {
    lastPoll=millis();requestStatus();
  } else
#endif
  if(millis()-lastPoll>=400) {lastPoll=millis();requestStatus();}
}
