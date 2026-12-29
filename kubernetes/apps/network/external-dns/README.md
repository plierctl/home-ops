tsig-keygen -a HMAC-SHA256 dhcpupdate

The output would be something similar to:

key "dhcpupdate" {
        algorithm hmac-sha256;
        secret "rgZrbe9tzrI5GbL7weyaIY7f9AKbq0xc+76XuoS2muI=";
};

Now that we have a key, we need to configure bind to use it. Go to Service >> BIND DNS Server. In the Settings tab, scroll down and click on Show Advanced Options and paste the key entry as returned by tsig-keygen at the Global Settings field and click on Save.

Next go to ACLs tab and click on Add

    ACLs
        General Options:
            ACL Name: DHCPUpdate-ACL
            Description: ACL for DHCP Updates
            Enter IP or network range block: key dhcpupdate

Click on Save. Now we have to change both the forward and reverse zones to use the dhcpupdate key for DNS updates.

For the forward zone, click on edit (pencil), go to the Master Zone Configuration section, and on allow-update field, select DHCPUpdate-ACL and click on Save.