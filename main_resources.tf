# Target Groups
resource "aws_lb_target_group" "blue" {
  name     = "cmtr-yhotz312-blue-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.main.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "cmtr-yhotz312-blue-tg"
  }
}

resource "aws_lb_target_group" "green" {
  name     = "cmtr-yhotz312-green-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.main.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "cmtr-yhotz312-green-tg"
  }
}

# Application Load Balancer
resource "aws_lb" "main" {
  name               = "cmtr-yhotz312-lb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [data.aws_security_group.lb.id]
  subnets            = [data.aws_subnet.public_1.id, data.aws_subnet.public_2.id]

  tags = {
    Name = "cmtr-yhotz312-lb"
  }
}

resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "forward"

    forward {
      target_group {
        arn    = aws_lb_target_group.blue.arn
        weight = var.blue_weight
      }

      target_group {
        arn    = aws_lb_target_group.green.arn
        weight = var.green_weight
      }
    }
  }
}

# Launch Templates
resource "aws_launch_template" "blue" {
  name = "cmtr-yhotz312-blue-template"

  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"

  vpc_security_group_ids = [
    data.aws_security_group.ssh.id,
    data.aws_security_group.http.id,
  ]

  user_data = base64encode(file("${path.module}/scripts/start-blue.sh"))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "cmtr-yhotz312-blue-instance"
    }
  }

  tags = {
    Name = "cmtr-yhotz312-blue-template"
  }
}

resource "aws_launch_template" "green" {
  name = "cmtr-yhotz312-green-template"

  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"

  vpc_security_group_ids = [
    data.aws_security_group.ssh.id,
    data.aws_security_group.http.id,
  ]

  user_data = base64encode(file("${path.module}/scripts/start-green.sh"))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "cmtr-yhotz312-green-instance"
    }
  }

  tags = {
    Name = "cmtr-yhotz312-green-template"
  }
}

# Auto Scaling Groups
resource "aws_autoscaling_group" "blue" {
  name     = "cmtr-yhotz312-blue-asg"
  min_size = 2
  max_size = 2

  vpc_zone_identifier = [
    data.aws_subnet.public_1.id,
    data.aws_subnet.public_2.id,
  ]

  target_group_arns = [aws_lb_target_group.blue.arn]

  launch_template {
    id      = aws_launch_template.blue.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "cmtr-yhotz312-blue-asg"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_group" "green" {
  name     = "cmtr-yhotz312-green-asg"
  min_size = 2
  max_size = 2

  vpc_zone_identifier = [
    data.aws_subnet.public_1.id,
    data.aws_subnet.public_2.id,
  ]

  target_group_arns = [aws_lb_target_group.green.arn]

  launch_template {
    id      = aws_launch_template.green.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "cmtr-yhotz312-green-asg"
    propagate_at_launch = true
  }
}
