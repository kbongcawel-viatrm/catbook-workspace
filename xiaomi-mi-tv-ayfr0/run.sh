echo "Preparing device..."
pkg update -y
pkg install -y bash android-tools curl

echo "Downloading needed files..."

curl -fL \
  https://raw.githubusercontent.com/kbongcawel-viatrm/catbook-workspace/feat/xiaomi-mi-tv-ayfr0-termux-toolkit/xiaomi-mi-tv-ayfr0/exe.sh \
  -o exe.sh

curl -fL \
  https://raw.githubusercontent.com/kbongcawel-viatrm/catbook-workspace/feat/xiaomi-mi-tv-ayfr0-termux-toolkit/xiaomi-mi-tv-ayfr0/test.sh \
  -o test.sh

echo "Adding executed permission to the bash scripts..."
chmod +x exe.sh
chmod +x test.sh


TV_IP=192.168.2.239 
ADB_PORT=5555

echo "running audit mode..."
bash exe.sh audit

echo "If audit mode looks OK then run the following commands..."

echo "Commands:"
echo "bash exe.sh debloat"
echo "bash exe.sh wallpaper"

echo "Post installation test"
echo "Run bash test.sh"



