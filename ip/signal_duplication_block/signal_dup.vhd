library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

---- Uncomment the following library declaration if instantiating
---- any Xilinx primitives in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity signal_duplicator is
    Generic (
      BUS_WIDTH          : integer  := 1
    );
    Port (
      INPUT              : in  std_logic_vector(BUS_WIDTH - 1 downto 0);
      OUTPUT1            : out std_logic_vector(BUS_WIDTH - 1 downto 0);
      OUTPUT2            : out std_logic_vector(BUS_WIDTH - 1 downto 0);
   );
end signal_duplicator;

architecture rtl of signal_duplicator is

   signal clk            : std_logic;
   

begin

      OUTPUT1(BUS_WIDTH - 1 downto 0) <= INPUT(BUS_WIDTH - 1 downto 0);
	  OUTPUT2(BUS_WIDTH - 1 downto 0) <= INPUT(BUS_WIDTH - 1 downto 0);

end rtl;
