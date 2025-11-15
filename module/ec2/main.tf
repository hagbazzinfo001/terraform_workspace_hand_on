


terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
  }
}



variable "cidr" {
  default = "10.0.0.0/16"
}
# --------------------------
# SSH Key Pair
# --------------------------
resource "aws_key_pair" "my_custom_key" {
  key_name   = "Provisioner-Automation"
  public_key = file("/home/vagrant/.ssh/my_custom_key.pub")
}
resource "aws_vpc" "myvpc" {
  cidr_block = var.cidr
}

resource "aws_subnet" "sub1" {
  vpc_id                  = aws_vpc.myvpc.id
  cidr_block              = "10.0.0.0/24"
  availability_zone       = var.az_value
  map_public_ip_on_launch = true
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.myvpc.id
}

resource "aws_route_table" "route_table" {
  vpc_id = aws_vpc.myvpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_route_table_association" "route_table_association1" {
  subnet_id      = aws_subnet.sub1.id
  route_table_id = aws_route_table.route_table.id
}

resource "aws_security_group" "webSg" {
  name   = "web"
  vpc_id = aws_vpc.myvpc.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


resource "aws_instance" "web_server" {
  ami                         =var.ami_value
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.my_custom_key.key_name
  vpc_security_group_ids      = [aws_security_group.webSg.id]
  subnet_id                   = aws_subnet.sub1.id
  associate_public_ip_address = true
  depends_on = [
  aws_route_table_association.route_table_association1
]

  tags = {
    Name = "${var.instance_name}"
  }

  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file("/home/vagrant/.ssh/my_custom_key")
    host        = self.public_ip
  }

  provisioner "remote-exec" {
    inline = [
      "sudo apt update -y",
      "sudo apt install -y nginx git curl",

      # Install Node 18
      "curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -",
      "sudo apt install -y nodejs",

      # Prepare deployment folder
      "sudo rm -rf /var/www/react-app",
      "sudo mkdir -p /var/www/react-app",
      "sudo chown -R ubuntu:ubuntu /var/www/react-app",

      # Clone your repo
      "cd /home/ubuntu && rm -rf react-src",
      "cd /home/ubuntu && git clone https://github.com/hagbazzinfo001/Projects-Catalog.git react-src",

      # Install dependencies + build
      "cd /home/ubuntu/react-src && npm install",
      "cd /home/ubuntu/react-src && npm run build",

      # Copy build files
      "sudo cp -r /home/ubuntu/react-src/dist/* /var/www/react-app/",

<<-EOF
sudo bash -c 'cat > /etc/nginx/sites-available/vite.conf <<NGINX
server {
    listen 80;
    server_name _;

    root /var/www/react-app;
    index index.html;

    location / {
        try_files \$uri /index.html;
    }

    location ~* \\.(js|css|png|jpg|jpeg|gif|svg|ico|json)$ {
        expires 7d;
        add_header Cache-Control "public";
    }
}
NGINX'
EOF
      ,
      

      "sudo ln -sf /etc/nginx/sites-available/vite.conf /etc/nginx/sites-enabled/vite.conf",
      "sudo rm -f /etc/nginx/sites-enabled/default",
      "sudo nginx -t",
      "sudo systemctl restart nginx"
    ]
  }
}
