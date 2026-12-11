provider "aws" {
  region = "us-east-1"
}
#Grupos de seguridad

#Instancias EC2
resource "aws_security_group" "gs_ec2_ev1" {
  name        = "sgp-instancias-ec2"
  description = "Grupo de seguridad para las instancias EC2, Evaluacion 1"
  vpc_id      = "vpc-0098cc45777949af0"
}
resource "aws_security_group" "gs_elb_ev1" {
  name        = "sgp-elb-ev1"
  description = "Grupo de seguridad para el balanceador de carga, Evaluacion 1"
  vpc_id      = "vpc-0098cc45777949af0"
}

#Reglas de entrada y salida
#Para las instancias
#De entrada
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.gs_ec2_ev1.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}
resource "aws_vpc_security_group_ingress_rule" "entrada_http_instancias" {
  security_group_id            = aws_security_group.gs_ec2_ev1.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.gs_elb_ev1.id
}
#De salida
resource "aws_vpc_security_group_egress_rule" "salida_todo_trafico_ec2" {
  security_group_id = aws_security_group.gs_ec2_ev1.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
#Para el ELB
#De entrada
resource "aws_vpc_security_group_ingress_rule" "entrada_http_instancias_elb" {
  security_group_id            = aws_security_group.gs_elb_ev1.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.gs_ec2_ev1.id
}
#Creacion de las instancias
resource "aws_instance" "mi_ec2_ev1" {
  count                  = 3
  ami                    = "ami-00be561c77abfcb70"
  instance_type          = "t3.medium"
  key_name               = "mi-par-claves-elb"
  vpc_security_group_ids = [aws_security_group.gs_ec2_ev1.id]


  tags = {
    Name = "Mi Instancia Evaluación - ${count.index + 1}"
  }

}
#Crear el ALB
resource "aws_lb" "mi-alb-ev1" {
  name               = "mi-alb-eval1"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.gs_elb_ev1.id]
  subnets            = ["subnet-02da2772c451a384d", "subnet-015e520e9cd50f658","subnet-02a2252a281d95b83", "subnet-09ccfe5ac1032ad3c", "subnet-08a66796c294c7efa", "subnet-0081a7d187d2a9706" ] #subnets publicas del VPC

  tags = {
    Name ="mi-alb-evaluacion1"
  }
}

#Crear el target group
resource "aws_lb_target_group" "mi-target-group-ev1" {
  name                          = "mi-target-group-evaluacion1"
  port                          = 80 
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance" 
  vpc_id                        = "vpc-0098cc45777949af0"
  load_balancing_algorithm_type = "round_robin"

  #heath checks
  health_check {
    enabled = true
    protocol            = "HTTP"
    port                = 80
    path                = "/"
    interval            = 30 
    timeout             = 5  
    healthy_threshold   = 2  
    unhealthy_threshold = 2  
    matcher = "200"
    
  }
  tags = {
    Name ="mi-target-group-ev1"
  }
}
//Asociar las instancias EC2 al target group
resource "aws_lb_target_group_attachment" "target-attachment-ec2" {
  count            = 3
  target_group_arn = aws_lb_target_group.mi-target-group-ev1.arn
  target_id        = aws_instance.mi_ec2_ev1[count.index].id
  port             = 80
}
#creacion del listener del ALB 
resource "aws_lb_listener" "mi-listener-ev1" {
  load_balancer_arn = aws_lb.mi-alb-ev1.arn
  port = 80
  protocol = "HTTP"
  default_action {
    type = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group-ev1.arn
  }
  
}
