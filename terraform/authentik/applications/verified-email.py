email = request.user.email
verified_email = request.user.attributes.get("verified_email")
return {
    "email": email,
    "email_verified": bool(email) and isinstance(verified_email, str) and verified_email.lower() == email.lower(),
}
