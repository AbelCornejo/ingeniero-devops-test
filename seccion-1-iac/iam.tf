data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRole"
    ]

    principals {
      type = "Service"

      identifiers = [
        "ec2.amazonaws.com"
      ]
    }
  }
}


resource "aws_iam_role" "ec2_s3_readonly" {
  name = "ec2-s3-readonly-role"

  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}


data "aws_iam_policy_document" "s3_readonly" {

  statement {
    effect = "Allow"

    actions = [
      "s3:ListBucket"
    ]

    resources = [
      aws_s3_bucket.test.arn
    ]
  }


  statement {
    effect = "Allow"

    actions = [
      "s3:GetObject"
    ]

    resources = [
      "${aws_s3_bucket.test.arn}/*"
    ]
  }
}


resource "aws_iam_policy" "s3_readonly" {
  name = "ec2-s3-readonly-policy"

  policy = data.aws_iam_policy_document.s3_readonly.json
}


resource "aws_iam_role_policy_attachment" "s3_readonly" {
  role       = aws_iam_role.ec2_s3_readonly.name
  policy_arn = aws_iam_policy.s3_readonly.arn
}


resource "aws_iam_instance_profile" "ec2_profile" {
  name = "ec2-s3-readonly-profile"

  role = aws_iam_role.ec2_s3_readonly.name
}