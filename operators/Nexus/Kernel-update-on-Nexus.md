### Kernel Update on Nexus (`nexus-p03.ci.psu.edu`)

#### Overview
The `nexus-p03.ci.psu.edu` server requires accessing through a bastion host because it is protected by a firewall. This server is managed by the Linux team and is configured for **automatic updates**, including kernel updates. 

Updates occur nightly at **4:00 AM**, as noted in the **Message of the Day (MOTD)** during login. IT professionals are not directly notified when updates are applied.

---

### Steps for Verifying and Applying Updates

1. **Check Update History**
   To see the history of updates applied by `yum`, use the following command:  
   ```bash
   yum history
   ```
   Identify the update you want to investigate by noting the **ID number** from the history list.

   Here is an example of yum history:
   ```bash
   $ yum history list
   ID  | Command line                                             | Date and time    | Action(s)  | Altered
   --------------------------------------------------------------------------------------------------------
    73 | update -e 0 -d 0 --skip-broken --nobest -y --color=never | 2024-11-15 04:26 | C, E, I, U |   18 EE
    72 | update -e 0 -d 0 --skip-broken --nobest -y --color=never | 2024-11-14 04:28 | C, E, I, U |  280 EE
   ```

2. **Get Details of Updates**
   For detailed information about a specific update, run:  
   ```bash
   yum history info <ID>
   ```
   This command will display:
   - Packages that were updated (e.g., kernel updates like `kernel-5.14.0-503.14.1.el9_5.x86_64`).
   - Additional actions taken during the update.

   Here is an example of a kernal package installed the last time `yum` was ran: 
   ```bash
   $ yum history info 73
   Not root, Subscription Management repositories not updated
   Transaction ID : 73
   Begin time     : Fri 15 Nov 2024 04:26:59 AM EST
   Begin rpmdb    : f6650b85e7df69efd4db3b5fa6a22fcca4516391ca0887acf14e7ca20827dcbe
   End time       : Fri 15 Nov 2024 04:27:57 AM EST (58 seconds)
   [...]
   Command Line   : update -e 0 -d 0 --skip-broken --nobest -y --color=never
   Comment        : 
   Packages Altered:
      Install       kernel-5.14.0-503.14.1.el9_5.x86_64              @rhel-9-for-x86_64-baseos-rpms
      Install       kernel-core-5.14.0-503.14.1.el9_5.x86_64         @rhel-9-for-x86_64-baseos-rpms
      Install       kernel-modules-5.14.0-503.14.1.el9_5.x86_64      @rhel-9-for-x86_64-baseos-rpms
      Install       kernel-modules-core-5.14.0-503.14.1.el9_5.x86_64 @rhel-9-for-x86_64-baseos-rpms
   [...]
   ```

3. **Verify Kernel Update**
   If the kernel has already been updated but a reboot is required, proceed with a restart to apply the updates. You can confirm this from the `yum history info` output.

### Reboot the Server

1. Execute the following command to reboot the server:  
   ```bash
   shutdown -r now "Rebooting to apply kernel update"
   ```
   - The `"now"` flag reboots the server immediately (with a default 1-minute delay).
   - The message `"Rebooting to apply kernel update"` is optional but recommended for logging purposes.

2. Wait for the reboot to complete. Services will shut down and restart automatically during this process.

### Post-Reboot Verification

1. **Reconnect via SSH**  
   After the reboot, SSH back into the server to confirm it's operational.

2. **Confirm Kernal update**
   In your SSH session with the Nexus server, verify the kernel has been updated
   ```bash
   uname -a
   ```
   - The `uname` command prints system information.  
   - The `-a` flag prints all the information including the kernel version

3. **Verify Web Service**  
   Open a browser and navigate to:  
   [https://nexus.util.k8s.psu.edu/](https://nexus.util.k8s.psu.edu/)  
   - Log in to the site to ensure services are running.

### Notes & Recommendations

- **Team Coordination**: Reboots for this kernel patch have been tested by other team members with success. Confidence in stability is high.
- **Communication**: Coordinate reboots with relevant stakeholders including SWE.
- **Timing**: Generally these updates can be performed during the lunch hour.

Once verified, no further action is required. The system is now up-to-date and ready for continued operation. 