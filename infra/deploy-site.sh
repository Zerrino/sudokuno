#!/bin/sh
# Deploie l'infra et/ou les fichiers du site sudokuno.app (compte perso, region us-east-1).
#   sh infra/deploy-site.sh dns     : stack sudokuno-dns (zone Route 53)
#   sh infra/deploy-site.sh stack   : stack sudokuno-site (S3, CloudFront, certificat, DNS)
#   sh infra/deploy-site.sh files   : envoie site/ dans le bucket puis vide le cache CloudFront
set -eu
cd "$(dirname "$0")/.."
REGION=us-east-1

out() {
  aws cloudformation describe-stacks --region "$REGION" --stack-name sudokuno-site \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text
}

case "${1:-}" in
  dns)
    aws cloudformation deploy --region "$REGION" --stack-name sudokuno-dns \
      --template-file infra/dns.yaml --tags project=sudokuno
    ;;
  stack)
    aws cloudformation deploy --region "$REGION" --stack-name sudokuno-site \
      --template-file infra/site.yaml --tags project=sudokuno
    ;;
  files)
    BUCKET=$(out BucketName)
    DIST=$(out DistributionId)
    # Pages : cache court ; images/CSS/JS : 1 jour ; fichiers de liens : type JSON impose par Apple/Google.
    aws s3 sync site/ "s3://$BUCKET/" --delete --exclude ".DS_Store" --exclude ".well-known/*" \
      --cache-control "public, max-age=300"
    # Types explicites : avec nosniff, une image envoyee sans son type ne s'affiche pas.
    aws s3 cp site/img "s3://$BUCKET/img" --recursive --exclude "*" --include "*.webp" \
      --content-type image/webp --cache-control "public, max-age=300"
    aws s3 cp site/fonts "s3://$BUCKET/fonts" --recursive --exclude "*" --include "*.woff2" \
      --content-type font/woff2 --cache-control "public, max-age=300"
    aws s3 cp site/.well-known/apple-app-site-association "s3://$BUCKET/.well-known/apple-app-site-association" \
      --content-type application/json --cache-control "public, max-age=3600"
    if [ -f site/.well-known/assetlinks.json ]; then
      aws s3 cp site/.well-known/assetlinks.json "s3://$BUCKET/.well-known/assetlinks.json" \
        --content-type application/json --cache-control "public, max-age=3600"
    fi
    aws cloudfront create-invalidation --distribution-id "$DIST" --paths "/*" --query Invalidation.Id --output text
    ;;
  *)
    echo "usage: sh infra/deploy-site.sh dns|stack|files" >&2
    exit 2
    ;;
esac
