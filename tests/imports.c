#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/avutil.h>
#include <libswresample/swresample.h>
#include <libswscale/swscale.h>

int main(void)
{
    return !(avcodec_version() && avformat_version() && avutil_version() &&
             swresample_version() && swscale_version());
}
