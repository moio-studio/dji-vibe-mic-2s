// Compile this file alone, without linking libusb. All USB calls below use an
// in-memory receiver. No connected device or personal identifiers are needed.
#include <chrono>
struct TestClock {
    using time_point=std::chrono::steady_clock::time_point;
    inline static time_point tick{};
    static time_point now() { return tick; }
};
#define MIC2S_TEST_CLOCK TestClock
#include "../Sources/Bridge/power.cpp"
#include <cassert>
#include <cstring>


using Bytes=std::vector<uint8_t>;

struct Fixture {
    unsigned receivers=1;
    uint16_t productIds[2]{0x4015, 0x4015};
    uint8_t mask=1, txMarker='A', rxMarker='B';
    bool recording=false, noise=false, loop=false, lowPower=false, autoRecord=false;
    bool recordButton=true, noiseButton=true;
    bool reject=false, loseFirst=false;
    bool corrupt=false, invalidEndpoint=false, nonBulkEndpoint=false;
    bool autoRecord2s=false, autoRecordRx=false;
    uint16_t remaining=42;
    uint8_t epIn=0x84, epOut=0x04, txByte25Extra=0;
    int extraEndpointCount=0;
    uint8_t epExtra=0x85;
    int alt=0;
    unsigned reads=0;
    unsigned writes=0;
    Packet command{};
    Bytes reply;
} fake;

static void seal(Bytes& b) {
    const auto n=b.size()+2;
    b[1]=n&255;
    b[2]=4|(n>>8);
    b[3]=dji::crc8(b.data(),3);
    auto crc=dji::crc16(b.data(),b.size());
    b.push_back(crc&255);
    b.push_back(crc>>8);
}

static Bytes status() {
    Bytes b{0x55,0,0,0,0x5a,2,0,0,0,0x5b,3,3,0,0};
    auto add=[&](uint8_t type,uint8_t index,const Bytes& value){
        b.insert(b.end(),{type,index,0,0,0,uint8_t(value.size())});
        b.insert(b.end(),value.begin(),value.end());
    };
    Bytes receiver(32), tx(26);
    receiver[24]=fake.mask;
    tx[0]=fake.noiseButton?0x80:0;
    tx[1]=fake.noise;
    tx[2]=fake.autoRecord?0x80:0;
    tx[3]=fake.recording?0x10:0;
    tx[5]=uint8_t((fake.recordButton?0x20:0)|(fake.lowPower?0x10:0)|(fake.loop?0x08:0));
    tx[10]=uint8_t(fake.remaining&0xff);
    tx[11]=uint8_t(fake.remaining>>8);
    tx[25]=uint8_t((fake.autoRecord2s?0x10:0)|(fake.autoRecordRx?0x20:0)|fake.txByte25Extra);
    add(1,0,Bytes(12,fake.rxMarker));
    add(3,0,receiver);
    add(1,fake.mask,Bytes(12,fake.txMarker));
    add(2,fake.mask,tx);
    b[12]=b.size()-14;
    seal(b);
    if (fake.corrupt) b.back()^=1;
    return b;
}

struct libusb_context {} ctx;
struct libusb_device {} first,second;
struct libusb_device_handle {} handle;
int libusb_init(libusb_context** c){ *c=&ctx;return 0; }
void libusb_exit(libusb_context*){}
ssize_t libusb_get_device_list(libusb_context*,libusb_device*** list){
    static libusb_device* devices[]{&first,&second,nullptr};
    *list=devices;
    return fake.receivers;
}
void libusb_free_device_list(libusb_device**,int){}
libusb_device* libusb_ref_device(libusb_device* device){ return device; }
void libusb_unref_device(libusb_device*){}
int libusb_get_device_descriptor(libusb_device* dev,libusb_device_descriptor* d){
    d->idVendor=0x2ca3;
    d->idProduct=dev==&second ? fake.productIds[1] : fake.productIds[0];
    return 0;
}
int libusb_get_active_config_descriptor(libusb_device*,libusb_config_descriptor** cfg){
    static libusb_endpoint_descriptor ep[3]{};
    ep[0].bmAttributes=fake.nonBulkEndpoint?3:2;
    ep[1].bmAttributes=2;
    ep[2].bmAttributes=2;
    ep[0].bEndpointAddress=fake.epIn;
    ep[1].bEndpointAddress=fake.invalidEndpoint?uint8_t(fake.epIn+1):fake.epOut;
    ep[2].bEndpointAddress=fake.epExtra;
    static libusb_interface_descriptor d{};
    d.bInterfaceNumber=4; d.bAlternateSetting=1; d.bInterfaceClass=255;
    d.bInterfaceSubClass=240; d.bInterfaceProtocol=1; d.bNumEndpoints=uint8_t(2+fake.extraEndpointCount);
    d.endpoint=ep;
    static libusb_interface iface{&d,1};
    static libusb_config_descriptor config{};
    config.bNumInterfaces=1; config.interface=&iface; *cfg=&config;
    return 0;
}
void libusb_free_config_descriptor(libusb_config_descriptor*){}
int libusb_open(libusb_device*,libusb_device_handle** h){ *h=&handle;return 0; }
void libusb_close(libusb_device_handle*){}
int libusb_claim_interface(libusb_device_handle*,int index){ assert(index==4);return 0; }
int libusb_release_interface(libusb_device_handle*,int index){ assert(index==4);return 0; }
int libusb_set_interface_alt_setting(libusb_device_handle*,int index,int alt){
    assert(index==4); fake.alt=alt; return 0;
}
int libusb_control_transfer(libusb_device_handle*,uint8_t type,uint8_t request,uint16_t,
                            uint16_t index,unsigned char* data,uint16_t length,unsigned){
    assert(type==0x81 && request==LIBUSB_REQUEST_GET_INTERFACE && index==4 && length==1);
    *data=fake.alt;
    return 1;
}
int libusb_bulk_transfer(libusb_device_handle*,unsigned char endpoint,unsigned char* data,
                        int length,int* transferred,unsigned timeout){
    assert(fake.alt==1);
    if (endpoint==fake.epIn) {
        ++fake.reads;
        TestClock::tick+=std::chrono::milliseconds(std::min(timeout,25u));
        Bytes report=status();
        report.insert(report.end(),fake.reply.begin(),fake.reply.end());
        fake.reply.clear();
        assert(int(report.size())<=length);
        std::memcpy(data,report.data(),report.size());
        *transferred=int(report.size());
        return 0;
    }
    assert(endpoint==fake.epOut && length==22);
    std::memcpy(fake.command.data(),data,22);
    assert(data[12]==fake.mask && !data[13] && !data[14] && !data[15]);
    assert(data[3]==dji::crc8(data,3) && dji::crc16(data,22)==0);
    *transferred=length;
    if (++fake.writes==1 && fake.loseFirst) return 0;
    if (!fake.reject) {
        if (data[16]==2) {
            assert(!data[19] && fake.recording);
            fake.recording=false;
        } else {
            assert(data[16]==0x38 && !fake.recording);
            fake.noise=data[19];
        }
    }
    fake.reply={0x55,0,0,0,0x5a,2,data[6],data[7],128,0x5b,1,uint8_t(fake.reject)};
    seal(fake.reply);
    return 0;
}

int main(){
    TX base;
    base.settings={{"record_button",1},{"noise_button",1},{"auto_record",0},
                   {"low_power_record",0},{"loop_record",0}};
    base.noise="none"; base.remaining=1;
    assert(eligibility(base)==Ready);
    // Loop, low-power, and startup auto-recording flags are allowed on DJI Mic Mini 2S.
    {
        auto relaxed=base;
        for (const char* key:{"auto_record","low_power_record","loop_record","auto_record_2s","auto_record_rx"}) {
            relaxed.settings[key]=1;
        }
        assert(eligibility(relaxed)==Ready);
        relaxed.remaining=0;
        assert(eligibility(relaxed)==Ready);
    }
    // At least one button must remain enabled and noise state must be known.
    {
        auto recOnly=base; recOnly.settings["noise_button"]=0;
        assert(eligibility(recOnly)==Ready);
        auto recNow=recOnly; recNow.recording=true;
        assert(edge(recOnly,recNow)==Edge::Record);
        auto ncNow=recOnly; ncNow.noise="basic";
        assert(edge(recOnly,ncNow)==Edge::Reject);
    }
    {
        auto ncOnly=base; ncOnly.settings["record_button"]=0; ncOnly.remaining=0;
        assert(eligibility(ncOnly)==Ready);
        auto ncNow=ncOnly; ncNow.noise="basic";
        assert(edge(ncOnly,ncNow)==Edge::Noise);
        auto recNow=ncOnly; recNow.recording=true;
        assert(edge(ncOnly,recNow)==Edge::Reject);
    }
    {
        auto neither=base;
        neither.settings["record_button"]=0;
        neither.settings["noise_button"]=0;
        assert(eligibility(neither)==Unsafe);
    }
    {
        auto unknownNoise=base; unknownNoise.noise="unknown";
        assert(eligibility(unknownNoise)==Unsafe);
    }
    auto conflict=base;
    conflict.remaining=0;
    assert(eligibility(conflict)==NoSpace);
    conflict.recording=true; conflict.noise="basic";
    assert(edge(base,conflict)==Edge::Reject);
    fake.receivers=0;
    assert(connectMic()==Interrupted);
    fake.receivers=2;
    assert(connectMic()==WrongDevice);
    fake=Fixture{}; fake.receivers=2; fake.productIds[0]=0x4015; fake.productIds[1]=0x4115;
    assert(connectMic()==WrongDevice);
    fake=Fixture{}; fake.receivers=1; fake.productIds[0]=0x9999;
    assert(connectMic()==Interrupted);
    fake=Fixture{}; fake.receivers=2; fake.productIds[0]=0x9999; fake.productIds[1]=0x4115;
    assert(connectMic()==Ready);
    disconnectMic();
    fake=Fixture{}; fake.mask=5;
    assert(connectMic()==WrongDevice);
    fake=Fixture{}; fake.invalidEndpoint=true;
    assert(connectMic()==Interrupted);
    fake=Fixture{}; fake.nonBulkEndpoint=true;
    assert(connectMic()==Interrupted);
    fake=Fixture{}; fake.extraEndpointCount=1; fake.epExtra=0x85;
    assert(connectMic()==Interrupted);
    fake=Fixture{}; fake.extraEndpointCount=1; fake.epExtra=0x05;
    assert(connectMic()==Interrupted);
    for (auto pair:std::initializer_list<std::pair<uint8_t,uint8_t>>{{0x81,0x01},{0x84,0x04}}) {
        fake=Fixture{}; fake.epIn=pair.first; fake.epOut=pair.second; fake.txByte25Extra=0x40;
        assert(connectMic()==Ready && fake.reads>0);
        fake.recording=true;
        assert(nextPower()==ReturnKey && restoreMic()==Ready && fake.writes==1);
        disconnectMic();
    }
    // Real DJI Mic Mini 2S config: loop_record=1, low_power_record=1, and auto_record*=1 must work seamlessly.
    fake=Fixture{}; fake.mask=2; fake.loop=true; fake.lowPower=true;
    fake.autoRecord=true; fake.autoRecord2s=true; fake.autoRecordRx=true; fake.remaining=0;
    assert(connectMic()==Ready && nextPower()==Waiting);
    fake.recording=true;
    assert(nextPower()==ReturnKey && restoreMic()==Ready && !fake.recording);
    assert(fake.writes==1 && fake.command[16]==2 && !fake.command[19]);
    TestClock::tick+=std::chrono::milliseconds(500);
    fake.noise=true;
    assert(nextPower()==UndoKey && restoreMic()==Ready && !fake.noise);
    assert(fake.writes==2 && fake.command[16]==0x38 && !fake.command[19]);
    disconnectMic();
    // Both buttons disabled triggers Unsafe and populates lastPowerDiagnostic().
    fake=Fixture{}; fake.recordButton=false; fake.noiseButton=false; fake.autoRecord2s=true; fake.autoRecordRx=true;
    assert(connectMic()==Unsafe && !fake.writes);
    assert(std::string(lastPowerDiagnostic()).find("rec_btn=0") != std::string::npos);
    assert(std::string(lastPowerDiagnostic()).find("nc_btn=0") != std::string::npos);
    assert(std::string(lastPowerDiagnostic()).find("auto_2s=1") != std::string::npos);
    assert(std::string(lastPowerDiagnostic()).find("auto_rx=1") != std::string::npos);
    assert(std::string(lastPowerDiagnostic()).find("v25=30") != std::string::npos);
    fake=Fixture{}; fake.corrupt=true;
    assert(connectMic()==Interrupted);
    fake=Fixture{}; fake.recording=true;
    assert(connectMic()==Busy && !fake.writes && fake.recording);
    assert(restoreMic()==Interrupted);
    fake.recording=false; fake.loop=true;
    assert(connectMic()==Ready && !fake.writes);
    disconnectMic();

    for (uint16_t pid:{0x4015, 0x4115}) for (uint8_t wire:{1,2,4,8}) {
        fake=Fixture{}; fake.productIds[0]=pid; fake.mask=wire; fake.noise=wire==4;
        assert(connectMic()==Ready && nextPower()==Waiting);
        fake.loseFirst=wire==8;
        fake.recording=true;
        assert(nextPower()==ReturnKey && fake.writes==0);
        assert(restoreMic()==Ready && !fake.recording);
        assert(fake.writes==(wire==8?2u:1u) && fake.command[16]==2 && !fake.command[19]);
        fake.noise=!fake.noise;
        assert(nextPower()==UndoKey);
        assert(restoreMic()==Waiting);
        assert(fake.noise==(wire==4) && fake.command[16]==0x38);
        TestClock::tick+=std::chrono::milliseconds(450);
        fake.noise=!fake.noise;
        assert(nextPower()==UndoKey);
        assert(restoreMic()==Ready);
        fake.recording=true;
        assert(nextPower()==ReturnKey);
        auto writes=fake.writes;
        disconnectMic();
        assert(fake.writes==writes && fake.recording && !fake.alt);
    }
    fake=Fixture{};
    assert(connectMic()==Ready);
    fake.noise=true;
    assert(nextPower()==UndoKey);
    disconnectMic();
    assert(fake.noise && !fake.writes && !fake.alt);
    assert(connectMic()==Ready && nextPower()==Waiting);
    fake.txMarker='C';
    assert(nextPower()==WrongDevice && !fake.writes);
    assert(connectMic()==Ready);
    fake.rxMarker='D';
    assert(nextPower()==WrongDevice && !fake.writes);
    assert(connectMic()==Ready);
    fake.mask=2;
    assert(nextPower()==WrongDevice && !fake.writes);
    assert(connectMic()==Ready);
    fake.loop=true; fake.recording=true;
    assert(nextPower()==ReturnKey && restoreMic()==Ready && !fake.recording);
    fake.recordButton=false; fake.noiseButton=false;
    assert(nextPower()==Unsafe && fake.writes==1);
    fake=Fixture{};
    assert(connectMic()==Ready);
    fake.recording=true;
    assert(nextPower()==ReturnKey);
    fake.receivers=2;
    assert(restoreMic()==WrongDevice && fake.recording && !fake.writes);
    fake=Fixture{};
    assert(connectMic()==Ready);
    fake.recording=true;
    assert(nextPower()==ReturnKey);
    fake.txMarker='C';
    assert(restoreMic()==WrongDevice && fake.recording && !fake.writes);
    fake=Fixture{};
    assert(connectMic()==Ready);
    fake.recording=true; fake.reject=true;
    assert(nextPower()==ReturnKey && restoreMic()==HardwareError);
    assert(fake.writes==1 && fake.recording && !fake.alt);
    puts("PASS offline USB discovery (0x4015 & 0x4115), dynamic bulk endpoints (0x81/0x01 & 0x84/0x04), 2S auto-record safety bits, mixed-PID rejection, all four TX slots, native behavior, retry and safety checks");
}
