#!/usr/bin/env bash
# Install Ruby 3.3.0 on WSL (Ubuntu) using rbenv
# Run: bash bin/install-ruby-wsl.sh

set -e

echo "=== Installing dependencies ==="
sudo apt-get update
sudo apt-get install -y \
  build-essential \
  libssl-dev \
  libreadline-dev \
  zlib1g-dev \
  libyaml-dev \
  libffi-dev \
  git \
  curl

echo ""
echo "=== Installing rbenv ==="
if [ -d "$HOME/.rbenv" ]; then
  echo "rbenv already installed, updating..."
  cd ~/.rbenv && git pull && cd -
else
  git clone https://github.com/rbenv/rbenv.git ~/.rbenv
fi

# Install ruby-build plugin
if [ -d "$HOME/.rbenv/plugins/ruby-build" ]; then
  echo "ruby-build already installed, updating..."
  cd ~/.rbenv/plugins/ruby-build && git pull && cd -
else
  git clone https://github.com/rbenv/ruby-build.git ~/.rbenv/plugins/ruby-build
fi

# Add rbenv to PATH (for current session and future)
export PATH="$HOME/.rbenv/bin:$PATH"
eval "$(rbenv init -)"

# Add to shell profile if not already there
if ! grep -q 'rbenv init' ~/.bashrc 2>/dev/null; then
  echo '' >> ~/.bashrc
  echo '# rbenv' >> ~/.bashrc
  echo 'export PATH="$HOME/.rbenv/bin:$PATH"' >> ~/.bashrc
  echo 'eval "$(rbenv init - bash)"' >> ~/.bashrc
  echo "Added rbenv to ~/.bashrc"
fi

echo ""
echo "=== Installing Ruby 3.3.0 ==="
rbenv install -s 3.3.0

echo ""
echo "=== Setting Ruby 3.3.0 as default ==="
rbenv global 3.3.0

echo ""
echo "=== Installing bundler ==="
gem install bundler

echo ""
echo "=== Done! ==="
echo "Run: source ~/.bashrc  (or open a new terminal)"
echo "Then: cd $(pwd) && bundle install"
