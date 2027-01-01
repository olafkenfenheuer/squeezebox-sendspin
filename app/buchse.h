// Kopfhoererbuchse: meldet, ob ein Kopfhoerer steckt, und schaltet im alten System den Ausgang um.
// Neuer Kernel: "Headphone Jack", Verstaerker und Ausgang schaltet der Kernel selbst.
// Altes System (2.6.26): "Headphone Switch", der Ausgang wird ueber "Endpoint" gewaehlt.
#pragma once
#include <fcntl.h>
#include <sound/asound.h>
#include <sys/ioctl.h>
#include <unistd.h>

#include <cstdio>
#include <cstring>
#include <ctime>

namespace sendspin {

class Buchse {
public:
    Buchse() {
        fd_ = ::open("/dev/snd/controlC0", O_RDWR | O_CLOEXEC);
        if (fd_ < 0) return;
        long v;
        if (read_int(SNDRV_CTL_ELEM_IFACE_CARD, "Headphone Jack", v)) art_ = NEU;
        else if (read_int(SNDRV_CTL_ELEM_IFACE_MIXER, "Headphone Switch", v)) art_ = ALT;
    }
    ~Buchse() { if (fd_ >= 0) ::close(fd_); }
    Buchse(const Buchse&) = delete;
    Buchse& operator=(const Buchse&) = delete;

    // hoechstens zweimal je Sekunde wirklich nachsehen
    bool kopfhoerer() {
        if (art_ == KEINE) return false;
        timespec ts{};
        clock_gettime(CLOCK_MONOTONIC, &ts);
        const long long now = ts.tv_sec * 1000LL + ts.tv_nsec / 1000000;
        if (now < naechste_) return steckt_;
        naechste_ = now + 500;
        long v = 0;
        const bool ok = art_ == NEU ? read_int(SNDRV_CTL_ELEM_IFACE_CARD, "Headphone Jack", v)
                                    : read_int(SNDRV_CTL_ELEM_IFACE_MIXER, "Headphone Switch", v);
        if (!ok || (v != 0) == steckt_) return steckt_;
        steckt_ = v != 0;
        fprintf(stderr, "Kopfhoerer %s\n", steckt_ ? "eingesteckt" : "abgezogen");
        if (art_ == ALT) write_enum("Endpoint", steckt_ ? 2 : 1);  // Off, Speaker, Headphone
        return steckt_;
    }

private:
    static void set_id(snd_ctl_elem_value& e, int iface, const char* name) {
        e.id.iface = iface;
        std::strncpy(reinterpret_cast<char*>(e.id.name), name, sizeof(e.id.name) - 1);
    }
    bool read_int(int iface, const char* name, long& v) {
        snd_ctl_elem_value e{};
        set_id(e, iface, name);
        if (ioctl(fd_, SNDRV_CTL_IOCTL_ELEM_READ, &e) < 0) return false;
        v = e.value.integer.value[0];
        return true;
    }
    void write_enum(const char* name, unsigned item) {
        snd_ctl_elem_value e{};
        set_id(e, SNDRV_CTL_ELEM_IFACE_MIXER, name);
        // der alte Treiber liest das Feld als Zahl (integer), auf 32 Bit liegt es an derselben Stelle
        e.value.enumerated.item[0] = item;
        if (ioctl(fd_, SNDRV_CTL_IOCTL_ELEM_WRITE, &e) < 0) perror("Endpoint");
    }

    enum { KEINE, NEU, ALT } art_ = KEINE;
    int fd_ = -1;
    bool steckt_ = false;
    long long naechste_ = 0;
};

}  // namespace sendspin
